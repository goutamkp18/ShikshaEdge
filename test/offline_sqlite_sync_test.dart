import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shiksha_edge/core/local_database/local_database.dart';
import 'package:shiksha_edge/models/classroom.dart';
import 'package:shiksha_edge/models/qr_transfer.dart';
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

  test('stores teacher profile, classrooms, students, and sync queue offline',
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
      name: 'Math 5A',
      grade: 5,
      section: 'A',
      academicYear: '2026-27',
      classroomCode: 'SE-G5-ABCD',
      syncStatus: RecordSyncStatus.pendingCreate,
      createdAt: now,
      updatedAt: now,
    );
    await db.upsertClassroom(classroom);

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

    // Add student + QR transfer
    final student = StudentProfile(
      id: 'stu-1',
      fullName: 'Rohan Kumar',
      grade: 5,
      studentCode: 'STU-123456',
      createdByTeacherId: 'teacher-1',
      overallMastery: 0.90,
      syncStatus: RecordSyncStatus.pendingCreate,
      createdAt: now,
      updatedAt: now,
    );
    await db.upsertStudent(student);
    await db.upsertEnrollment(
      id: 'enr-1',
      classroomId: 'cls-1',
      studentId: 'stu-1',
      status: 'active',
      syncStatus: RecordSyncStatus.pendingCreate,
    );

    final transfer = QrPayloadParser.parse(
      rawValue: jsonEncode({
        'app': 'shikshaedge',
        'student_name': 'Rohan Kumar',
        'grade': 5,
        'bkt_mastery_score': 90,
      }),
      transferId: 'qr-1',
      teacherId: 'teacher-1',
      defaultClassroomId: 'cls-1',
    );
    await db.upsertQrTransfer(transfer);

    final counts = await db.getTeacherDashboardCounts('teacher-1');
    expect(counts['classrooms'], 1);
    expect(counts['students'], 1);
    expect(counts['peerMentors'], 1);
    expect(counts['qrTransfers'], 1);
  });
}
