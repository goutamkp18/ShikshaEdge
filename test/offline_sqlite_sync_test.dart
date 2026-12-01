import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shiksha_edge/core/local_database/local_database.dart';
import 'package:shiksha_edge/models/classroom.dart';
import 'package:shiksha_edge/models/classroom_join_request.dart';
import 'package:shiksha_edge/models/student_profile.dart';
import 'package:shiksha_edge/models/sync_operation.dart';
import 'package:shiksha_edge/models/teacher_profile.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  late LocalDatabase db;

  setUp(() {
    db = LocalDatabase.forTesting(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
  });

  tearDown(() async {
    await db.close();
  });

  test(
      'stores teacher profile, classrooms, join requests (Awaiting Sync), and approved students offline',
      () async {
    final now = DateTime.now().toUtc();
    final teacher = TeacherProfile(
      id: 'teacher-1',
      fullName: 'Priya Verma',
      email: 'priya@school.edu',
      schoolName: 'Kendriya Vidyalaya',
      district: 'Bengaluru Urban',
      state: 'Karnataka',
      schoolType: 'Kendriya Vidyalaya',
      gradesTaught: const [4, 5],
      role: UserRole.teacher,
      isApproved: true,
      approvalStatus: ApprovalStatus.approved,
      createdAt: now,
      updatedAt: now,
    );

    await db.upsertProfile(teacher);
    final loadedTeacher = await db.getProfileById('teacher-1');
    expect(loadedTeacher, isNotNull);
    expect(loadedTeacher!.isApprovedTeacher, isTrue);
    expect(loadedTeacher.district, 'Bengaluru Urban');

    final classroom = Classroom(
      id: 'cls-1',
      teacherId: 'teacher-1',
      schoolName: 'Kendriya Vidyalaya',
      teacherName: 'Priya Verma',
      name: 'Math 5A',
      grade: 5,
      subject: 'Mathematics',
      section: 'A',
      academicYear: '2026-27',
      classroomCode: 'SE-G5-ABCD',
      syncStatus: RecordSyncStatus.pendingCreate,
      createdAt: now,
      updatedAt: now,
    );
    await db.upsertClassroom(classroom);
    expect(classroom.classId, 'class_5');

    await db.enqueueSyncOperation(
      SyncOperation(
        id: 'op-1',
        entityType: SyncEntityType.classroom,
        recordId: 'cls-1',
        operationType: SyncOperationType.create,
        payloadJson: jsonEncode(classroom.toRemoteInsert()),
        userId: 'teacher-1',
        createdAt: now,
        updatedAt: now,
      ),
    );

    // Editing same offline-created classroom deduplicates into 1 pending create
    await db.enqueueSyncOperation(
      SyncOperation(
        id: 'op-2',
        entityType: SyncEntityType.classroom,
        recordId: 'cls-1',
        operationType: SyncOperationType.update,
        payloadJson: jsonEncode(
          classroom.copyWith(name: 'Math 5A Updated').toRemoteInsert(),
        ),
        userId: 'teacher-1',
        createdAt: now,
        updatedAt: now,
      ),
    );

    final pending = await db.getPendingSyncOperations('teacher-1');
    expect(pending.length, 1);
    expect(pending.first.operationType, SyncOperationType.create);

    // Store a synced pending join request and approve it offline
    final joinReq = ClassroomJoinRequest(
      requestId: 'req-1',
      studentId: 'stu-1',
      classroomId: 'cls-1',
      status: JoinRequestStatus.pending,
      requestedAt: now,
      studentName: 'Aarav',
      studentIdentifier: 'STU-9988',
      studentGrade: 5,
      studentSchoolName: 'Kendriya Vidyalaya',
      classroomName: 'Math 5A',
    );
    await db.upsertJoinRequest('teacher-1', joinReq);

    final offlineApproved = joinReq.copyWith(
      status: JoinRequestStatus.approved,
      reviewedAt: now,
      syncStatus: RecordSyncStatus.pendingUpdate,
      pendingOperationId: 'op-review-1',
    );
    await db.upsertJoinRequest('teacher-1', offlineApproved);
    await db.enqueueSyncOperation(
      SyncOperation(
        id: 'op-review-1',
        entityType: SyncEntityType.joinRequestReview,
        recordId: 'req-1',
        operationType: SyncOperationType.update,
        payloadJson: jsonEncode({
          'request_id': 'req-1',
          'decision': 'approved',
          'operation_id': 'op-review-1',
        }),
        userId: 'teacher-1',
        createdAt: now,
        updatedAt: now,
      ),
    );

    final requests = await db.getJoinRequestsForTeacher('teacher-1');
    expect(requests.length, 1);
    expect(requests.first.isAwaitingSync, isTrue);
    expect(requests.first.pendingOperationId, 'op-review-1');

    // Approved student list only shows server-confirmed classroom_students memberships
    final student = StudentProfile(
      id: 'stu-1',
      fullName: 'Aarav',
      studentCode: 'STU-9988',
      grade: 5,
      schoolName: 'Kendriya Vidyalaya',
      overallMastery: 0.72,
      syncStatus: RecordSyncStatus.synced,
      createdAt: now,
      updatedAt: now,
    );
    await db.upsertStudent(student);
    expect(await db.getApprovedStudentsForTeacher('teacher-1'), isEmpty);

    await db.replaceRemoteEnrollmentsForClassrooms(
      const ['cls-1'],
      [
        {
          'id': 'enr-1',
          'classroom_id': 'cls-1',
          'student_id': 'stu-1',
          'status': 'active',
        },
      ],
    );

    final approvedStudents =
        await db.getApprovedStudentsForTeacher('teacher-1');
    expect(approvedStudents.length, 1);
    expect(approvedStudents.first.fullName, 'Aarav');

    final counts = await db.getTeacherDashboardCounts('teacher-1');
    expect(counts['classrooms'], 1);
    expect(counts['students'], 1);
    expect(counts['pendingSync'], 2);
  });
}
