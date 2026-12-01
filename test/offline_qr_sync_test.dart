import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shiksha_edge/core/connectivity/connectivity_service.dart';
import 'package:shiksha_edge/core/local_database/local_database.dart';
import 'package:shiksha_edge/core/secure_storage/secure_session_storage.dart';
import 'package:shiksha_edge/core/synchronization/qr_sync_service.dart';
import 'package:shiksha_edge/core/synchronization/sync_engine.dart';
import 'package:shiksha_edge/data/remote/supabase_remote_datasource.dart';
import 'package:shiksha_edge/models/classroom.dart';
import 'package:shiksha_edge/models/qr_sync_payload.dart';
import 'package:shiksha_edge/models/student_profile.dart';
import 'package:shiksha_edge/models/sync_operation.dart';
import 'package:shiksha_edge/models/teacher_profile.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();

  late LocalDatabase db;
  late QrSyncService qrService;
  late TeacherProfile teacher;
  late Classroom classroom;

  setUp(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/connectivity'),
      (call) async => ['none'],
    );
    db = LocalDatabase.forTesting(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    final connectivity = ConnectivityNotifier();
    final syncEngine = SyncEngine(
      localDb: db,
      remote: SupabaseRemoteDatasource(
        SupabaseClient('https://example.supabase.co', 'anon-key'),
      ),
      connectivity: connectivity,
      sessionStorage: SecureSessionStorage(),
    );
    qrService = QrSyncService(localDb: db, syncEngine: syncEngine);

    final now = DateTime.now().toUtc();
    teacher = TeacherProfile(
      id: 'teacher-1',
      fullName: 'Kartik',
      email: 'kartik@school.edu',
      schoolId: 'school-1',
      schoolName: 'Pragnya English Medium School',
      gradesTaught: const [5],
      role: UserRole.teacher,
      isApproved: true,
      approvalStatus: ApprovalStatus.approved,
      createdAt: now,
      updatedAt: now,
    );
    await db.upsertProfile(teacher);

    classroom = Classroom(
      id: 'cls-1',
      teacherId: 'teacher-1',
      schoolId: 'school-1',
      schoolName: 'Pragnya English Medium School',
      teacherName: 'Kartik',
      name: 'Math 5A',
      grade: 5,
      subject: 'Mathematics',
      academicYear: '2026-27',
      classroomCode: 'SE-G5-ABCD',
      createdAt: now,
      updatedAt: now,
    );
    await db.upsertClassroom(classroom);

    await db.upsertStudent(
      StudentProfile(
        id: 'stu-1',
        fullName: 'Aarav',
        studentCode: '9876543210',
        grade: 5,
        schoolId: 'school-1',
        schoolName: 'Pragnya English Medium School',
        createdAt: now,
        updatedAt: now,
      ),
    );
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
  });

  tearDown(() async {
    await db.close();
  });

  QrSyncEnvelope buildStudentEnvelope({
    String syncId = 'sync-1',
    String classroomId = 'cls-1',
    String schoolId = 'school-1',
    DateTime? expiresAt,
    int attemptCount = 1,
  }) {
    final now = DateTime.now().toUtc();
    return QrSyncEnvelope.signed(
      syncId: syncId,
      senderApp: QrSyncEnvelope.studentAppId,
      senderId: 'stu-1',
      audience: 'teacher',
      schoolId: schoolId,
      schoolName: 'Pragnya English Medium School',
      classroomId: classroomId,
      createdAt: now,
      expiresAt: expiresAt ?? now.add(const Duration(hours: 24)),
      dataType: QrSyncDataType.studentLearningSync,
      records: {
        'student': {
          'id': 'stu-1',
          'name': 'Aarav',
          'student_identifier': '9876543210',
          'grade': 5,
        },
        'learning_progress': [
          {
            'operation_id': 'op-lp-1',
            'record_id': 'lp-1',
            'lesson_id': 'lesson-fractions-1',
            'is_completed': true,
            'last_slide_index': 6,
            'completed_at': now.toIso8601String(),
            'updated_at': now.toIso8601String(),
          },
        ],
        'assessments': [
          for (var i = 0; i < attemptCount; i++)
            {
              'operation_id': 'op-att-$i',
              'record_id': 'att-$i',
              'question_id': 'q-$i',
              'topic_id': 'Fractions',
              'skill_id': 'skill-1',
              'is_correct': true,
              'mastery_before': 0.35,
              'mastery_after': 0.65,
              'answered_at': now.toIso8601String(),
              'created_at': now.toIso8601String(),
            },
        ],
        'topic_mastery': [
          {
            'operation_id': 'op-m-1',
            'record_id': 'm-1',
            'skill_id': 'skill-1',
            'topic': 'Fractions',
            'mastery_probability': 0.65,
            'attempts_count': attemptCount,
            'correct_count': attemptCount,
            'last_updated_at': now.toIso8601String(),
          },
        ],
      },
    );
  }

  test('imports valid student QR, prevents duplicates, and queues internet sync',
      () async {
    final env = buildStudentEnvelope();
    final summary = await qrService.importStudentQrEnvelope(
      envelope: env,
      teacher: teacher,
    );

    expect(summary.learningRecordsReceived, 1);
    expect(summary.assessmentRecordsReceived, 1);
    expect(summary.alreadyImportedCount, 0);
    expect(summary.awaitingSyncCount, 3);

    final attempts = await db.getStudentAttemptsForStudent('stu-1');
    expect(attempts.length, 1);
    expect(attempts.first['question_id'], 'q-0');

    final progress = await db.getLessonProgressForStudent('stu-1');
    expect(progress.length, 1);
    expect(progress.first['is_completed'], 1);

    final pending = await db.getPendingSyncOperations('teacher-1');
    expect(pending.length, 1);
    expect(pending.first.entityType, SyncEntityType.qrStudentSync);

    // Scanning the exact same QR again skips all 3 already-imported operations
    final dupSummary = await qrService.importStudentQrEnvelope(
      envelope: env,
      teacher: teacher,
    );
    expect(dupSummary.learningRecordsReceived, 0);
    expect(dupSummary.assessmentRecordsReceived, 0);
    expect(dupSummary.alreadyImportedCount, 3);
    expect(dupSummary.awaitingSyncCount, 0);
  });

  test('splits large payloads into multi-QR chunks and detects missing chunks',
      () {
    final env = buildStudentEnvelope(attemptCount: 15);
    final chunks = QrChunker.splitEnvelope(env, maxSegmentLength: 180);
    expect(chunks.length, greaterThan(1));

    final reassembler = QrChunkReassembler();
    // Scan chunk 1
    final p1 = reassembler.addRawScan(chunks.first.encode());
    expect(p1.isComplete, isFalse);
    expect(p1.missingChunkNumbers, contains(2));

    // Duplicate chunk 1
    final dup = reassembler.addRawScan(chunks.first.encode());
    expect(dup.isDuplicateChunk, isTrue);
    expect(dup.isComplete, isFalse);

    // Scan remaining chunks
    ChunkScanProgress? last;
    for (var i = 1; i < chunks.length; i++) {
      last = reassembler.addRawScan(chunks[i].encode());
    }
    expect(last!.isComplete, isTrue);
    expect(last.completedEnvelope!.syncId, env.syncId);
    expect(last.completedEnvelope!.verifyIntegrity(), isTrue);
  });

  test('rejects expired, tampered, and unauthorized QR payloads', () async {
    final expired = buildStudentEnvelope(
      syncId: 'sync-expired',
      expiresAt: DateTime.now().toUtc().subtract(const Duration(minutes: 5)),
    );
    await expectLater(
      () => qrService.importStudentQrEnvelope(
        envelope: expired,
        teacher: teacher,
      ),
      throwsA(isA<QrSyncValidationException>()),
    );

    final wrongSchool = buildStudentEnvelope(
      syncId: 'sync-wrong-school',
      schoolId: 'other-school',
    );
    await expectLater(
      () => qrService.importStudentQrEnvelope(
        envelope: wrongSchool,
        teacher: teacher,
      ),
      throwsA(isA<QrSyncValidationException>()),
    );

    final wrongClass = buildStudentEnvelope(
      syncId: 'sync-wrong-class',
      classroomId: 'cls-unknown',
    );
    await expectLater(
      () => qrService.importStudentQrEnvelope(
        envelope: wrongClass,
        teacher: teacher,
      ),
      throwsA(isA<QrSyncValidationException>()),
    );

    // Tampered checksum
    final validMap = buildStudentEnvelope(syncId: 'sync-tampered').toJson();
    validMap['integrity_sha256'] = 'deadbeef';
    final tampered = QrSyncEnvelope.fromJson(
      jsonDecode(jsonEncode(validMap)) as Map<String, dynamic>,
    );
    await expectLater(
      () => qrService.importStudentQrEnvelope(
        envelope: tampered,
        teacher: teacher,
      ),
      throwsA(isA<QrSyncValidationException>()),
    );
  });

  test('generates signed Teacher QR bundle for authorized classroom', () async {
    final bundle = await qrService.generateTeacherQrPayload(
      teacher: teacher,
      classroom: classroom,
    );
    expect(bundle.chunks, isNotEmpty);
    expect(bundle.envelope.senderApp, QrSyncEnvelope.teacherAppId);
    expect(bundle.envelope.verifyIntegrity(), isTrue);

    final history = await db.getQrSyncHistoryForTeacher('teacher-1');
    expect(history.length, 1);
    expect(history.first.direction, 'teacher_to_student');
  });
}
