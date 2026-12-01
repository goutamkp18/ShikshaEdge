import 'dart:convert';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shiksha_edge/core/connectivity/connectivity_service.dart';
import 'package:shiksha_edge/core/constants/app_constants.dart';
import 'package:shiksha_edge/core/local_database/local_database.dart';
import 'package:shiksha_edge/core/synchronization/sync_engine.dart';
import 'package:shiksha_edge/models/classroom.dart';
import 'package:shiksha_edge/models/qr_transfer.dart';
import 'package:shiksha_edge/models/school_info.dart';
import 'package:shiksha_edge/models/student_profile.dart';
import 'package:shiksha_edge/models/student_progress.dart';
import 'package:shiksha_edge/models/sync_operation.dart';
import 'package:shiksha_edge/repositories/auth_repository.dart';
import 'package:uuid/uuid.dart';

class TeacherRepository {
  TeacherRepository({
    required LocalDatabase localDb,
    required SyncEngine syncEngine,
    required ConnectivityNotifier connectivity,
  })  : _localDb = localDb,
        _syncEngine = syncEngine,
        _connectivity = connectivity;

  final LocalDatabase _localDb;
  final SyncEngine _syncEngine;
  final ConnectivityNotifier _connectivity;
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
    required String name,
    required int grade,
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
      name: name.trim(),
      grade: grade,
      section: section?.trim().isEmpty == true ? null : section?.trim(),
      academicYear: academicYear.trim(),
      description:
          description?.trim().isEmpty == true ? null : description?.trim(),
      classroomCode: code,
      status: 'active',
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
    String? section,
    required String academicYear,
    String? description,
  }) async {
    if (!AppConstants.supportedGrades.contains(grade)) {
      throw ArgumentError('ShikshaEdge supports only Grades 3 through 8.');
    }

    final now = DateTime.now().toUtc();
    final nextStatus = existing.syncStatus == RecordSyncStatus.pendingCreate
        ? RecordSyncStatus.pendingCreate
        : RecordSyncStatus.pendingUpdate;

    final updated = existing.copyWith(
      name: name.trim(),
      grade: grade,
      section: section?.trim().isEmpty == true ? null : section?.trim(),
      academicYear: academicYear.trim(),
      description:
          description?.trim().isEmpty == true ? null : description?.trim(),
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
  // Students & BKT Progress
  // ---------------------------------------------------------------------------

  Future<List<StudentProfile>> getStudents(
    String teacherId, {
    String? classroomId,
  }) {
    return _localDb.getStudentsForTeacher(teacherId, classroomId: classroomId);
  }

  Future<List<TopicMastery>> getStudentTopicMastery(String studentId) {
    return _localDb.getTopicMasteryForStudent(studentId);
  }

  Future<StudentProfile> createOrUpdateStudentOfflineFirst({
    required String teacherId,
    String? existingId,
    required String fullName,
    required int grade,
    String? schoolId,
    String? classroomId,
  }) async {
    if (!AppConstants.supportedGrades.contains(grade)) {
      throw ArgumentError('ShikshaEdge supports only Grades 3 through 8.');
    }

    final now = DateTime.now().toUtc();
    final isCreate = existingId == null;
    final id = existingId ?? _uuid.v4();
    final student = StudentProfile(
      id: id,
      fullName: fullName.trim(),
      grade: grade,
      studentCode: isCreate ? _generateStudentCode() : null,
      schoolId: schoolId,
      createdByTeacherId: teacherId,
      classroomId: classroomId,
      syncStatus: isCreate
          ? RecordSyncStatus.pendingCreate
          : RecordSyncStatus.pendingUpdate,
      createdAt: now,
      updatedAt: now,
    );

    await _localDb.upsertStudent(student);
    await _localDb.enqueueSyncOperation(
      SyncOperation(
        id: _uuid.v4(),
        entityType: SyncEntityType.student,
        recordId: student.id,
        operationType:
            isCreate ? SyncOperationType.create : SyncOperationType.update,
        payloadJson: jsonEncode(student.toRemoteUpsert()
          ..['version'] = student.version
          ..['created_at'] = student.createdAt.toIso8601String()
          ..['updated_at'] = student.updatedAt.toIso8601String()),
        userId: teacherId,
        createdAt: now,
        updatedAt: now,
      ),
    );

    if (classroomId != null && classroomId.isNotEmpty) {
      final enrollmentId = _uuid.v4();
      await _localDb.upsertEnrollment(
        id: enrollmentId,
        classroomId: classroomId,
        studentId: student.id,
        status: 'active',
        syncStatus: RecordSyncStatus.pendingCreate,
      );
      await _localDb.enqueueSyncOperation(
        SyncOperation(
          id: _uuid.v4(),
          entityType: SyncEntityType.classroomEnrollment,
          recordId: enrollmentId,
          operationType: SyncOperationType.create,
          payloadJson: jsonEncode({
            'classroom_id': classroomId,
            'student_id': student.id,
            'status': 'active',
          }),
          userId: teacherId,
          createdAt: now,
          updatedAt: now,
        ),
      );
    }

    await _syncEngine.refreshPendingBadge(teacherId);
    if (_connectivity.isCurrentlyOnline) {
      await _syncEngine.synchronize(userId: teacherId, isAdmin: false);
    }
    return student;
  }

  Future<void> assignStudentToClassroomOfflineFirst({
    required String teacherId,
    required String studentId,
    required String classroomId,
  }) async {
    final now = DateTime.now().toUtc();
    final enrollmentId = _uuid.v4();
    await _localDb.upsertEnrollment(
      id: enrollmentId,
      classroomId: classroomId,
      studentId: studentId,
      status: 'active',
      syncStatus: RecordSyncStatus.pendingCreate,
    );
    await _localDb.enqueueSyncOperation(
      SyncOperation(
        id: _uuid.v4(),
        entityType: SyncEntityType.classroomEnrollment,
        recordId: enrollmentId,
        operationType: SyncOperationType.create,
        payloadJson: jsonEncode({
          'classroom_id': classroomId,
          'student_id': studentId,
          'status': 'active',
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
  }

  // ---------------------------------------------------------------------------
  // QR Progress Transfers
  // ---------------------------------------------------------------------------

  Future<List<QrProgressTransfer>> getQrTransfers(String teacherId) {
    return _localDb.getQrTransfersForTeacher(teacherId);
  }

  Future<QrProgressTransfer> saveQrProgressTransferOfflineFirst({
    required String rawQrValue,
    required String teacherId,
    String? classroomId,
  }) async {
    final transfer = QrPayloadParser.parse(
      rawValue: rawQrValue,
      transferId: _uuid.v4(),
      teacherId: teacherId,
      defaultClassroomId: classroomId,
    );

    final now = DateTime.now().toUtc();
    final resolvedStudentId = transfer.studentId ?? _uuid.v4();

    // Ensure student record exists locally and reflects latest BKT mastery.
    final mastery01 = transfer.bktMasteryScore != null
        ? (transfer.bktMasteryScore! / 100.0).clamp(0.0, 1.0)
        : null;

    final student = StudentProfile(
      id: resolvedStudentId,
      fullName: transfer.studentName,
      grade: transfer.grade,
      studentCode: transfer.studentCode ?? _generateStudentCode(),
      createdByTeacherId: teacherId,
      classroomId: transfer.classroomId,
      overallMastery: mastery01,
      syncStatus: RecordSyncStatus.pendingCreate,
      createdAt: now,
      updatedAt: now,
    );

    await _localDb.upsertStudent(student);
    await _localDb.enqueueSyncOperation(
      SyncOperation(
        id: _uuid.v4(),
        entityType: SyncEntityType.student,
        recordId: student.id,
        operationType: SyncOperationType.create,
        payloadJson: jsonEncode(student.toRemoteUpsert()
          ..['version'] = student.version
          ..['created_at'] = student.createdAt.toIso8601String()
          ..['updated_at'] = student.updatedAt.toIso8601String()),
        userId: teacherId,
        createdAt: now,
        updatedAt: now,
      ),
    );

    if (transfer.topics.isNotEmpty) {
      await _localDb.upsertTopicMasteries(
        studentId: resolvedStudentId,
        classroomId: transfer.classroomId,
        topics: transfer.topics,
      );
    }

    if (transfer.classroomId != null && transfer.classroomId!.isNotEmpty) {
      final enrollmentId = _uuid.v4();
      await _localDb.upsertEnrollment(
        id: enrollmentId,
        classroomId: transfer.classroomId!,
        studentId: resolvedStudentId,
        status: 'active',
        syncStatus: RecordSyncStatus.pendingCreate,
      );
      await _localDb.enqueueSyncOperation(
        SyncOperation(
          id: _uuid.v4(),
          entityType: SyncEntityType.classroomEnrollment,
          recordId: enrollmentId,
          operationType: SyncOperationType.create,
          payloadJson: jsonEncode({
            'classroom_id': transfer.classroomId!,
            'student_id': resolvedStudentId,
            'status': 'active',
          }),
          userId: teacherId,
          createdAt: now,
          updatedAt: now,
        ),
      );
    }

    final savedTransfer = transfer.copyWith(studentId: resolvedStudentId);
    await _localDb.upsertQrTransfer(savedTransfer);
    await _localDb.enqueueSyncOperation(
      SyncOperation(
        id: _uuid.v4(),
        entityType: SyncEntityType.qrTransfer,
        recordId: savedTransfer.id,
        operationType: SyncOperationType.create,
        payloadJson: jsonEncode({
          ...savedTransfer.toRemoteInsert(),
          'scanned_at': savedTransfer.scannedAt.toIso8601String(),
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

    return savedTransfer;
  }

  Future<List<SyncOperation>> getSyncQueue(String teacherId) {
    return _localDb.getAllSyncOperations(teacherId);
  }

  Future<SyncResult> syncNow(String teacherId) {
    return _syncEngine.synchronize(userId: teacherId, isAdmin: false);
  }

  Future<void> resolveConflictKeepLocal(SyncOperation op) async {
    await _syncEngine.resolveConflictKeepLocal(op);
    await _syncEngine.refreshPendingBadge(op.userId);
  }

  Future<void> resolveConflictAcceptServer(SyncOperation op) async {
    await _syncEngine.resolveConflictAcceptServer(op);
    await _syncEngine.refreshPendingBadge(op.userId);
  }

  String _generateCandidateCode(int grade) {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rand = Random.secure();
    final suffix = List.generate(4, (_) => chars[rand.nextInt(chars.length)]).join();
    return 'SE-G$grade-$suffix';
  }

  String _generateStudentCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rand = Random.secure();
    final suffix = List.generate(6, (_) => chars[rand.nextInt(chars.length)]).join();
    return 'STU-$suffix';
  }
}

final teacherRepositoryProvider = Provider<TeacherRepository>((ref) {
  return TeacherRepository(
    localDb: ref.watch(localDatabaseProvider),
    syncEngine: ref.watch(syncEngineProvider),
    connectivity: ref.read(connectivityProvider.notifier),
  );
});
