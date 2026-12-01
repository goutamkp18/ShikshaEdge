import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shiksha_edge/core/analytics/classroom_analytics.dart';
import 'package:shiksha_edge/core/connectivity/connectivity_service.dart';
import 'package:shiksha_edge/core/constants/app_constants.dart';
import 'package:shiksha_edge/core/local_database/local_database.dart';
import 'package:shiksha_edge/core/synchronization/qr_sync_service.dart';
import 'package:shiksha_edge/core/synchronization/sync_engine.dart';
import 'package:shiksha_edge/data/remote/supabase_remote_datasource.dart';
import 'package:shiksha_edge/models/classroom.dart';
import 'package:shiksha_edge/models/classroom_join_request.dart';
import 'package:shiksha_edge/models/qr_sync_payload.dart';
import 'package:shiksha_edge/models/school_info.dart';
import 'package:shiksha_edge/models/student_profile.dart';
import 'package:shiksha_edge/models/student_progress.dart';
import 'package:shiksha_edge/models/sync_operation.dart';
import 'package:shiksha_edge/repositories/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

class TeacherRepository {
  TeacherRepository({
    required LocalDatabase localDb,
    required SyncEngine syncEngine,
    required ConnectivityNotifier connectivity,
    required SupabaseRemoteDatasource remote,
  })  : _localDb = localDb,
        _syncEngine = syncEngine,
        _connectivity = connectivity,
        _remote = remote;

  final LocalDatabase _localDb;
  final SyncEngine _syncEngine;
  final ConnectivityNotifier _connectivity;
  final SupabaseRemoteDatasource _remote;
  final _uuid = const Uuid();

  Future<Map<String, int>> getDashboardCounts(String teacherId) {
    return _localDb.getTeacherDashboardCounts(teacherId);
  }

  Future<List<SchoolInfo>> getSchools() => _localDb.getSchools();

  Future<List<Classroom>> getClassrooms(String teacherId) {
    return _localDb.getClassroomsForTeacher(teacherId);
  }

  Future<Classroom?> getClassroomById(String id) {
    return _localDb.getClassroomById(id);
  }

  Future<Classroom> createClassroomOfflineFirst({
    required String teacherId,
    String? schoolId,
    String? schoolName,
    String? teacherName,
    required String name,
    required int grade,
    String? subject,
    String? section,
    required String academicYear,
    String? description,
  }) async {
    if (!AppConstants.supportedGrades.contains(grade)) {
      throw ArgumentError('ShikshaEdge supports only Grades 3 through 8.');
    }

    final now = DateTime.now().toUtc();
    final id = _uuid.v4();
    final code = _generateCandidateCode(grade);

    final classroom = Classroom(
      id: id,
      teacherId: teacherId,
      schoolId: schoolId,
      schoolName: schoolName,
      teacherName: teacherName,
      name: name.trim(),
      grade: grade,
      subject: subject?.trim().isEmpty == true ? null : subject?.trim(),
      section: section?.trim().isEmpty == true ? null : section?.trim(),
      academicYear: academicYear.trim(),
      description:
          description?.trim().isEmpty == true ? null : description?.trim(),
      classroomCode: code,
      status: 'active',
      isActive: true,
      version: 1,
      syncStatus: RecordSyncStatus.pendingCreate,
      createdAt: now,
      updatedAt: now,
    );

    await _localDb.upsertClassroom(classroom);
    await _localDb.enqueueSyncOperation(
      SyncOperation(
        id: _uuid.v4(),
        entityType: SyncEntityType.classroom,
        recordId: classroom.id,
        operationType: SyncOperationType.create,
        payloadJson: jsonEncode(classroom.toRemoteInsert()
          ..['school_name'] = classroom.schoolName
          ..['teacher_name'] = classroom.teacherName
          ..['version'] = classroom.version
          ..['created_at'] = classroom.createdAt.toIso8601String()
          ..['updated_at'] = classroom.updatedAt.toIso8601String()),
        userId: teacherId,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await _syncEngine.refreshPendingBadge(teacherId);

    if (_connectivity.isCurrentlyOnline) {
      await _syncEngine.synchronize(userId: teacherId, isAdmin: false);
    }

    return (await _localDb.getClassroomById(id)) ?? classroom;
  }

  Future<Classroom> updateClassroomOfflineFirst({
    required Classroom existing,
    required String name,
    required int grade,
    String? subject,
    String? section,
    required String academicYear,
    String? description,
    bool? isActive,
  }) async {
    if (!AppConstants.supportedGrades.contains(grade)) {
      throw ArgumentError('ShikshaEdge supports only Grades 3 through 8.');
    }

    final now = DateTime.now().toUtc();
    final nextStatus = existing.syncStatus == RecordSyncStatus.pendingCreate
        ? RecordSyncStatus.pendingCreate
        : RecordSyncStatus.pendingUpdate;
    final activeFlag = isActive ?? existing.isActive;

    final updated = existing.copyWith(
      name: name.trim(),
      grade: grade,
      subject: subject?.trim().isEmpty == true ? null : subject?.trim(),
      section: section?.trim().isEmpty == true ? null : section?.trim(),
      academicYear: academicYear.trim(),
      description:
          description?.trim().isEmpty == true ? null : description?.trim(),
      isActive: activeFlag,
      status: activeFlag ? 'active' : 'inactive',
      syncStatus: nextStatus,
      updatedAt: now,
    );

    await _localDb.upsertClassroom(updated);
    await _localDb.enqueueSyncOperation(
      SyncOperation(
        id: _uuid.v4(),
        entityType: SyncEntityType.classroom,
        recordId: updated.id,
        operationType: nextStatus == RecordSyncStatus.pendingCreate
            ? SyncOperationType.create
            : SyncOperationType.update,
        payloadJson: jsonEncode(updated.toRemoteInsert()
          ..['school_name'] = updated.schoolName
          ..['teacher_name'] = updated.teacherName
          ..['version'] = updated.version
          ..['created_at'] = updated.createdAt.toIso8601String()
          ..['updated_at'] = updated.updatedAt.toIso8601String()),
        userId: existing.teacherId,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await _syncEngine.refreshPendingBadge(existing.teacherId);

    if (_connectivity.isCurrentlyOnline) {
      await _syncEngine.synchronize(userId: existing.teacherId, isAdmin: false);
    }

    return (await _localDb.getClassroomById(updated.id)) ?? updated;
  }

  Future<void> deleteClassroomOfflineFirst(Classroom classroom) async {
    final now = DateTime.now().toUtc();
    if (classroom.syncStatus == RecordSyncStatus.pendingCreate) {
      await _localDb.deleteClassroomHard(classroom.id);
      await _localDb.enqueueSyncOperation(
        SyncOperation(
          id: _uuid.v4(),
          entityType: SyncEntityType.classroom,
          recordId: classroom.id,
          operationType: SyncOperationType.delete,
          payloadJson: jsonEncode({'id': classroom.id}),
          userId: classroom.teacherId,
          createdAt: now,
          updatedAt: now,
        ),
      );
    } else {
      final marked = classroom.copyWith(
        syncStatus: RecordSyncStatus.pendingDelete,
        isActive: false,
        status: 'archived',
        deletedAt: now,
        updatedAt: now,
      );
      await _localDb.upsertClassroom(marked);
      await _localDb.enqueueSyncOperation(
        SyncOperation(
          id: _uuid.v4(),
          entityType: SyncEntityType.classroom,
          recordId: classroom.id,
          operationType: SyncOperationType.delete,
          payloadJson: jsonEncode(marked.toRemoteInsert()),
          userId: classroom.teacherId,
          createdAt: now,
          updatedAt: now,
        ),
      );
    }

    await _syncEngine.refreshPendingBadge(classroom.teacherId);
    if (_connectivity.isCurrentlyOnline) {
      await _syncEngine.synchronize(userId: classroom.teacherId, isAdmin: false);
    }
  }

  // ---------------------------------------------------------------------------
  // Approved Students & BKT Progress (Read-only; populated via join approvals)
  // ---------------------------------------------------------------------------

  Future<List<StudentProfile>> getApprovedStudents(
    String teacherId, {
    String? classroomId,
  }) {
    return _localDb.getApprovedStudentsForTeacher(
      teacherId,
      classroomId: classroomId,
    );
  }

  Future<List<TopicMastery>> getStudentTopicMastery(String studentId) {
    return _localDb.getTopicMasteryForStudent(studentId);
  }

  Future<TeacherAnalyticsSummary> getTeacherAnalytics(String teacherId) async {
    final classrooms = await _localDb.getClassroomsForTeacher(teacherId);
    final pendingRequests = await _localDb.getJoinRequestsForTeacher(
      teacherId,
      status: 'pending',
    );
    final byClassroom = <String, List<StudentProfile>>{};
    final allIds = <String>{};
    for (final c in classrooms) {
      final students = await _localDb.getApprovedStudentsForTeacher(
        teacherId,
        classroomId: c.id,
      );
      byClassroom[c.id] = students;
      for (final s in students) {
        allIds.add(s.id);
      }
    }
    final attempts =
        await _localDb.getAttemptRecordsForStudents(allIds.toList());
    return ClassroomAnalyticsCalculator.computeTeacherOverview(
      classrooms: classrooms,
      approvedStudentsByClassroom: byClassroom,
      allAttempts: attempts,
      pendingJoinRequests: pendingRequests.length,
    );
  }

  Future<ClassroomAnalyticsSummary> getClassroomAnalytics(
    String teacherId,
    Classroom classroom,
  ) async {
    final students = await _localDb.getApprovedStudentsForTeacher(
      teacherId,
      classroomId: classroom.id,
    );
    final attempts = await _localDb.getAttemptRecordsForStudents(
      students.map((s) => s.id).toList(),
    );
    return ClassroomAnalyticsCalculator.computeClassroomAnalytics(
      classroom: classroom,
      approvedStudents: students,
      allAttempts: attempts,
    );
  }

  Future<StudentAnalyticsSummary> getStudentAnalytics(
    StudentProfile student, {
    String? classroomClassId,
  }) async {
    final attempts = await _localDb.getAttemptRecordsForStudent(student.id);
    return ClassroomAnalyticsCalculator.computeStudentAnalytics(
      student: student,
      studentAttempts: attempts,
      classroomClassId: classroomClassId,
    );
  }

  RealtimeChannel subscribeRealtime({
    required String teacherId,
    required VoidCallback onRelevantChange,
  }) {
    return _remote.subscribeToTeacherRealtime(
      teacherId: teacherId,
      onRelevantChange: onRelevantChange,
    );
  }

  Future<void> unsubscribeRealtime(RealtimeChannel? channel) {
    return _remote.unsubscribeChannel(channel);
  }

  // ---------------------------------------------------------------------------
  // Student Join Requests (Approve / Reject with offline queue)
  // ---------------------------------------------------------------------------

  Future<List<ClassroomJoinRequest>> getJoinRequests(
    String teacherId, {
    String? status,
    String? classroomId,
  }) {
    return _localDb.getJoinRequestsForTeacher(
      teacherId,
      status: status,
      classroomId: classroomId,
    );
  }

  Future<ClassroomJoinRequest> reviewJoinRequestOfflineFirst({
    required String teacherId,
    required ClassroomJoinRequest request,
    required JoinRequestStatus decision,
    String? rejectionReason,
  }) async {
    if (decision != JoinRequestStatus.approved &&
        decision != JoinRequestStatus.rejected) {
      throw ArgumentError('Join request decision must be approved or rejected.');
    }

    final now = DateTime.now().toUtc();
    final operationId = _uuid.v4();
    final trimmedReason = rejectionReason?.trim().isEmpty == true
        ? null
        : rejectionReason?.trim();

    final updated = request.copyWith(
      status: decision,
      reviewedAt: now,
      rejectionReason: trimmedReason,
      syncStatus: RecordSyncStatus.pendingUpdate,
      pendingOperationId: operationId,
    );

    await _localDb.upsertJoinRequest(teacherId, updated);
    await _localDb.enqueueSyncOperation(
      SyncOperation(
        id: operationId,
        entityType: SyncEntityType.joinRequestReview,
        recordId: request.requestId,
        operationType: SyncOperationType.update,
        payloadJson: jsonEncode({
          'request_id': request.requestId,
          'classroom_id': request.classroomId,
          'student_id': request.studentId,
          'decision': decision.value,
          'rejection_reason': trimmedReason,
          'operation_id': operationId,
        }),
        userId: teacherId,
        createdAt: now,
        updatedAt: now,
      ),
    );
    await _syncEngine.refreshPendingBadge(teacherId);

    if (_connectivity.isCurrentlyOnline) {
      await _syncEngine.synchronize(userId: teacherId, isAdmin: false);
    }

    final latest = await _localDb.getJoinRequestsForTeacher(teacherId);
    for (final item in latest) {
      if (item.requestId == request.requestId) return item;
    }
    return updated;
  }

  // ---------------------------------------------------------------------------
  // Sync Queue & Conflicts
  // ---------------------------------------------------------------------------

  Future<List<SyncOperation>> getSyncQueue(String teacherId) {
    return _localDb.getAllSyncOperations(teacherId);
  }

  Future<SyncResult> syncNow(String teacherId) {
    return _syncEngine.synchronize(userId: teacherId, isAdmin: false);
  }

  Future<SyncResult> retryFailedOperations(String teacherId) async {
    final ops = await _localDb.getAllSyncOperations(teacherId);
    for (final op in ops) {
      if (op.status == QueueItemStatus.failed) {
        await _localDb.updateSyncOperationStatus(
          id: op.id,
          status: QueueItemStatus.pending,
          retryCount: 0,
          errorDetails: null,
        );
      }
    }
    return _syncEngine.synchronize(userId: teacherId, isAdmin: false);
  }

  Future<void> discardFailedOperation(SyncOperation op) async {
    await _localDb.deleteSyncOperation(op.id);
    await _syncEngine.refreshPendingBadge(op.userId);
    if (_connectivity.isCurrentlyOnline) {
      await _syncEngine.synchronize(userId: op.userId, isAdmin: false);
    }
  }

  Future<void> resolveConflictKeepLocal(SyncOperation op) async {
    await _syncEngine.resolveConflictKeepLocal(op);
    await _syncEngine.refreshPendingBadge(op.userId);
  }

  Future<void> resolveConflictAcceptServer(SyncOperation op) async {
    await _syncEngine.resolveConflictAcceptServer(op);
    await _syncEngine.refreshPendingBadge(op.userId);
  }

  Future<List<QrSyncHistoryItem>> getQrSyncHistory(String teacherId) {
    return _localDb.getQrSyncHistoryForTeacher(teacherId);
  }

  Future<Map<String, int>> getQrSyncStats(String teacherId) {
    return _localDb.getQrSyncStats(teacherId);
  }

  String _generateCandidateCode(int grade) {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rand = Random.secure();
    final suffix =
        List.generate(4, (_) => chars[rand.nextInt(chars.length)]).join();
    return 'SE-G$grade-$suffix';
  }
}

final teacherRepositoryProvider = Provider<TeacherRepository>((ref) {
  return TeacherRepository(
    localDb: ref.watch(localDatabaseProvider),
    syncEngine: ref.watch(syncEngineProvider),
    connectivity: ref.read(connectivityProvider.notifier),
    remote: ref.watch(remoteDatasourceProvider),
  );
});

final qrSyncServiceProvider = Provider<QrSyncService>((ref) {
  return QrSyncService(
    localDb: ref.watch(localDatabaseProvider),
    syncEngine: ref.watch(syncEngineProvider),
  );
});
