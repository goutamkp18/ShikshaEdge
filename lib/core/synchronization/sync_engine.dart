import 'dart:convert';

import 'package:shiksha_edge/core/analytics/classroom_analytics.dart';
import 'package:shiksha_edge/core/connectivity/connectivity_service.dart';
import 'package:shiksha_edge/core/constants/app_constants.dart';
import 'package:shiksha_edge/core/local_database/local_database.dart';
import 'package:shiksha_edge/core/secure_storage/secure_session_storage.dart';
import 'package:shiksha_edge/data/remote/supabase_remote_datasource.dart';
import 'package:shiksha_edge/models/classroom.dart';
import 'package:shiksha_edge/models/classroom_join_request.dart';
import 'package:shiksha_edge/models/qr_sync_payload.dart';
import 'package:shiksha_edge/models/student_progress.dart';
import 'package:shiksha_edge/models/sync_operation.dart';
import 'package:shiksha_edge/models/teacher_profile.dart';

class SyncResult {
  const SyncResult({
    required this.syncedCount,
    required this.failedCount,
    required this.conflictCount,
    this.errorMessage,
  });

  final int syncedCount;
  final int failedCount;
  final int conflictCount;
  final String? errorMessage;

  bool get hasErrors => failedCount > 0 || errorMessage != null;
}

class SyncEngine {
  SyncEngine({
    required LocalDatabase localDb,
    required SupabaseRemoteDatasource remote,
    required ConnectivityNotifier connectivity,
    required SecureSessionStorage sessionStorage,
  })  : _localDb = localDb,
        _remote = remote,
        _connectivity = connectivity,
        _sessionStorage = sessionStorage;

  final LocalDatabase _localDb;
  final SupabaseRemoteDatasource _remote;
  final ConnectivityNotifier _connectivity;
  final SecureSessionStorage _sessionStorage;

  bool _isRunning = false;

  Future<void> refreshPendingBadge(String userId) async {
    final count = await _localDb.getPendingCount(userId);
    _connectivity.setPendingCount(count);
  }

  /// Runs a full bidirectional sync for an authenticated user:
  /// 1. Verifies online reachability + active Supabase session + role/approval.
  /// 2. Uploads queued local operations in FIFO order with conflict detection.
  /// 3. Pulls latest server records and merges into SQLite.
  Future<SyncResult> synchronize({
    required String userId,
    required bool isAdmin,
  }) async {
    if (_isRunning) {
      return const SyncResult(
        syncedCount: 0,
        failedCount: 0,
        conflictCount: 0,
      );
    }

    _isRunning = true;
    _connectivity.setSyncing(true);

    var syncedCount = 0;
    var failedCount = 0;
    var conflictCount = 0;

    try {
      final online = await _connectivity.refreshStatus();
      if (!online) {
        final pending = await _localDb.getPendingCount(userId);
        _connectivity.setPendingCount(pending);
        _connectivity.setSyncing(false);
        return const SyncResult(
          syncedCount: 0,
          failedCount: 0,
          conflictCount: 0,
          errorMessage: 'Device is offline. Changes remain queued locally.',
        );
      }

      // Revalidate session and server-authoritative profile/approval status.
      final freshProfile = await _remote.fetchCurrentUserProfile(userId);
      if (freshProfile == null) {
        _connectivity.recordSyncFailure(
          'Session expired or profile unavailable. Please sign in again.',
          await _localDb.getPendingCount(userId),
        );
        return const SyncResult(
          syncedCount: 0,
          failedCount: 0,
          conflictCount: 0,
          errorMessage: 'Session expired. Please re-authenticate online.',
        );
      }

      await _localDb.upsertProfile(freshProfile);

      if (!freshProfile.isApprovedTeacher && !freshProfile.isAdmin) {
        final pending = await _localDb.getPendingCount(userId);
        _connectivity.recordSyncFailure(
          'Account is not approved for synchronization.',
          pending,
        );
        return const SyncResult(
          syncedCount: 0,
          failedCount: 0,
          conflictCount: 0,
          errorMessage: 'Account is awaiting approval or restricted.',
        );
      }

      if (freshProfile.isAdmin || isAdmin) {
        // Admin portal: pull latest teacher requests & schools
        final teachers = await _remote.fetchAllTeacherProfiles();
        await _localDb.upsertProfiles(teachers);
        final schools = await _remote.fetchSchools();
        await _localDb.upsertSchools(schools);
      } else {
        // Teacher portal: push queued mutations first
        final queue = await _localDb.getPendingSyncOperations(userId);
        for (final op in queue) {
          if (op.retryCount >= AppConstants.maxSyncRetries) {
            failedCount++;
            continue;
          }

          await _localDb.updateSyncOperationStatus(
            id: op.id,
            status: QueueItemStatus.inProgress,
          );

          try {
            final outcome = await _processOperation(op);
            if (outcome == _OpOutcome.synced) {
              await _localDb.deleteSyncOperation(op.id);
              syncedCount++;
            } else if (outcome == _OpOutcome.conflict) {
              conflictCount++;
            }
          } catch (e) {
            failedCount++;
            await _localDb.updateSyncOperationStatus(
              id: op.id,
              status: QueueItemStatus.failed,
              retryCount: op.retryCount + 1,
              errorDetails: e.toString(),
            );
          }
        }

        // Pull fresh authorized teacher data from Supabase
        await _pullTeacherData(freshProfile);
      }

      final now = DateTime.now().toUtc();
      await _sessionStorage.setLastSyncAt(now);
      final remainingPending = await _localDb.getPendingCount(userId);

      if (failedCount > 0 || conflictCount > 0) {
        final msg = conflictCount > 0
            ? '$conflictCount conflict(s) require resolution.'
            : '$failedCount operation(s) failed and remain queued.';
        _connectivity.recordSyncFailure(msg, remainingPending);
      } else {
        _connectivity.recordSyncSuccess(now, remainingPending);
      }

      return SyncResult(
        syncedCount: syncedCount,
        failedCount: failedCount,
        conflictCount: conflictCount,
      );
    } catch (e) {
      final pending = await _localDb.getPendingCount(userId);
      _connectivity.recordSyncFailure(e.toString(), pending);
      return SyncResult(
        syncedCount: syncedCount,
        failedCount: failedCount + 1,
        conflictCount: conflictCount,
        errorMessage: e.toString(),
      );
    } finally {
      _isRunning = false;
    }
  }

  Future<_OpOutcome> _processOperation(SyncOperation op) async {
    final payload = jsonDecode(op.payloadJson) as Map<String, dynamic>;

    switch (op.entityType) {
      case SyncEntityType.classroom:
        return _syncClassroomOp(op, payload);
      case SyncEntityType.joinRequestReview:
        return _syncJoinRequestReviewOp(op, payload);
      case SyncEntityType.qrStudentSync:
        return _syncQrStudentOp(op, payload);
    }
  }

  Future<_OpOutcome> _syncClassroomOp(
    SyncOperation op,
    Map<String, dynamic> payload,
  ) async {
    final local = Classroom.fromJson(payload);

    if (op.operationType == SyncOperationType.create) {
      final remote = await _remote.upsertClassroom(local);
      await _localDb.upsertClassroom(
        remote.copyWith(syncStatus: RecordSyncStatus.synced),
      );
      return _OpOutcome.synced;
    }

    if (op.operationType == SyncOperationType.update) {
      final existingRemote = await _remote.fetchClassroomById(local.id);
      if (existingRemote != null && existingRemote.version > local.version) {
        // Conflict: server record was modified since last local sync
        await _localDb.upsertClassroom(
          local.copyWith(syncStatus: RecordSyncStatus.conflict),
        );
        await _localDb.updateSyncOperationStatus(
          id: op.id,
          status: QueueItemStatus.conflict,
          errorDetails:
              'Server record has newer version (${existingRemote.version} vs ${local.version}).',
          conflictServerJson: jsonEncode(existingRemote.toRemoteInsert()
            ..['version'] = existingRemote.version
            ..['updated_at'] = existingRemote.updatedAt.toIso8601String()
            ..['created_at'] = existingRemote.createdAt.toIso8601String()),
        );
        return _OpOutcome.conflict;
      }

      final updated = await _remote.updateClassroom(local);
      await _localDb.upsertClassroom(
        updated.copyWith(syncStatus: RecordSyncStatus.synced),
      );
      return _OpOutcome.synced;
    }

    // Delete
    await _remote.deleteOrArchiveClassroom(local.id);
    await _localDb.deleteClassroomHard(local.id);
    return _OpOutcome.synced;
  }

  Future<_OpOutcome> _syncJoinRequestReviewOp(
    SyncOperation op,
    Map<String, dynamic> payload,
  ) async {
    final requestId = payload['request_id'] as String;
    final decision = payload['decision'] as String;
    final rejectionReason = payload['rejection_reason'] as String?;

    await _remote.reviewJoinRequest(
      requestId: requestId,
      decision: decision,
      rejectionReason: rejectionReason,
      operationId: op.id,
    );

    final existing = await _localDb.getJoinRequestsForTeacher(op.userId);
    for (final req in existing) {
      if (req.requestId == requestId) {
        await _localDb.upsertJoinRequest(
          op.userId,
          req.copyWith(
            status: JoinRequestStatus.fromString(decision),
            rejectionReason: rejectionReason,
            reviewedAt: DateTime.now().toUtc(),
            syncStatus: RecordSyncStatus.synced,
            pendingOperationId: null,
          ),
        );
        break;
      }
    }

    return _OpOutcome.synced;
  }

  Future<_OpOutcome> _syncQrStudentOp(
    SyncOperation op,
    Map<String, dynamic> payload,
  ) async {
    final syncId = (payload['sync_id'] ?? op.id).toString();
    try {
      await _remote.importStudentQrSyncBatch(payload);
      await _localDb.markQrSyncOperationsSynced(
        syncId: syncId,
        syncedAt: DateTime.now().toUtc(),
      );
      return _OpOutcome.synced;
    } catch (e) {
      await _localDb.updateQrSyncHistoryStatus(
        syncId: syncId,
        status: QrSyncTransferStatus.failed,
        errorDetails: e.toString(),
      );
      rethrow;
    }
  }

  Future<void> _pullTeacherData(TeacherProfile profile) async {
    if (profile.schoolId != null) {
      final schools = await _remote.fetchSchools(schoolId: profile.schoolId);
      await _localDb.upsertSchools(schools);
    }

    final remoteClassrooms = await _remote.fetchTeacherClassrooms(profile.id);
    await _localDb.mergeRemoteClassrooms(profile.id, remoteClassrooms);

    final classroomIds = remoteClassrooms.map((c) => c.id).toList();
    final enrollments = await _remote.fetchEnrollmentsForClassrooms(classroomIds);
    await _localDb.replaceRemoteEnrollmentsForClassrooms(
      classroomIds,
      enrollments,
    );

    final activeStudentIds = enrollments
        .where((e) => (e['status']?.toString() ?? 'active') == 'active')
        .map((e) => e['student_id']?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();

    final approvedStudents = activeStudentIds.isNotEmpty
        ? await _remote.fetchStudentsByIds(activeStudentIds)
        : await _remote.fetchApprovedStudentsForTeacher(profile.id);

    final attempts = activeStudentIds.isNotEmpty
        ? await _remote.fetchAttemptsForStudents(activeStudentIds)
        : const <StudentAttemptRecord>[];
    if (attempts.isNotEmpty) {
      await _localDb.upsertStudentAttempts(attempts);
    }

    // Group valid attempts by student to update local BKT mastery & topic mastery
    final attemptsByStudent = <String, List<StudentAttemptRecord>>{};
    for (final a in attempts) {
      if (!ClassroomAnalyticsCalculator.isValidAcademicAttempt(a)) continue;
      attemptsByStudent.putIfAbsent(a.studentId, () => []).add(a);
    }

    for (final student in approvedStudents) {
      final studentAttempts = attemptsByStudent[student.id] ?? const [];
      double? computedOverall = student.overallMastery;
      if (studentAttempts.isNotEmpty) {
        final summary = ClassroomAnalyticsCalculator.computeStudentAnalytics(
          student: student,
          studentAttempts: studentAttempts,
        );
        if (summary.latestSkillMasteries.isNotEmpty) {
          computedOverall = summary.latestSkillMasteries
                  .map((m) => m.latestMastery)
                  .reduce((a, b) => a + b) /
              summary.latestSkillMasteries.length;
          await _localDb.upsertTopicMasteries(
            studentId: student.id,
            classroomId: student.classroomId,
            topics: summary.latestSkillMasteries
                .map((m) => TopicMastery(
                      topic: m.label,
                      masteryProbability: m.latestMastery,
                      attemptCount: m.attempts,
                      correctCount: 0,
                      lastAttemptAt: m.lastAttemptAt,
                    ))
                .toList(),
          );
        }
      }
      await _localDb.upsertStudent(
        student.copyWith(
          overallMastery: computedOverall,
          syncStatus: RecordSyncStatus.synced,
        ),
      );
    }

    final joinRequests = await _remote.fetchTeacherJoinRequests();
    await _localDb.mergeRemoteJoinRequests(profile.id, joinRequests);
  }

  Future<void> resolveConflictKeepLocal(SyncOperation op) async {
    final payload = jsonDecode(op.payloadJson) as Map<String, dynamic>;
    final server = op.conflictServerJson != null
        ? jsonDecode(op.conflictServerJson!) as Map<String, dynamic>
        : null;
    final serverVersion = (server?['version'] as num?)?.toInt() ?? 1;
    payload['version'] = serverVersion;

    await _localDb.updateSyncOperationStatus(
      id: op.id,
      status: QueueItemStatus.pending,
      errorDetails: null,
    );

    if (op.entityType == SyncEntityType.classroom) {
      final c = Classroom.fromJson(payload).copyWith(
        version: serverVersion,
        syncStatus: RecordSyncStatus.pendingUpdate,
      );
      await _localDb.upsertClassroom(c);
      await _localDb.enqueueSyncOperation(
        SyncOperation(
          id: op.id,
          entityType: op.entityType,
          recordId: op.recordId,
          operationType: SyncOperationType.update,
          payloadJson: jsonEncode(c.toRemoteInsert()
            ..['version'] = serverVersion
            ..['created_at'] = c.createdAt.toIso8601String()
            ..['updated_at'] = c.updatedAt.toIso8601String()),
          userId: op.userId,
          createdAt: op.createdAt,
          updatedAt: DateTime.now().toUtc(),
        ),
      );
    }
  }

  Future<void> resolveConflictAcceptServer(SyncOperation op) async {
    if (op.conflictServerJson != null) {
      final serverMap =
          jsonDecode(op.conflictServerJson!) as Map<String, dynamic>;
      if (op.entityType == SyncEntityType.classroom) {
        final serverClassroom = Classroom.fromJson(serverMap)
            .copyWith(syncStatus: RecordSyncStatus.synced);
        await _localDb.upsertClassroom(serverClassroom);
      }
    }
    await _localDb.deleteSyncOperation(op.id);
  }
}

enum _OpOutcome { synced, conflict }
