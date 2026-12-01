import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:shikshaedge/core/database/database_helper.dart';
import 'package:shikshaedge/models/models.dart';
import 'package:shikshaedge/models/qr_sync_payload.dart';
import 'package:shikshaedge/repositories/qr_sync_repository.dart';
import 'package:shikshaedge/services/qr_sync/qr_chunk_service.dart';
import 'package:shikshaedge/services/qr_sync/qr_payload_codec.dart';
import 'package:shikshaedge/services/qr_sync/student_qr_sync_service.dart';
import 'package:shikshaedge/services/qr_sync/teacher_qr_import_service.dart';

void main() {
  sqfliteFfiInit();
  final factory = databaseFactoryFfi;
  late Database db;

  setUp(() async {
    db = await factory.openDatabase(inMemoryDatabasePath);
    DatabaseHelper.setTestDatabase(db);
    await DatabaseHelper.instance.createDatabaseForTest(db, 9);
  });

  tearDown(() async {
    DatabaseHelper.setTestDatabase(null);
    await db.close();
  });

  Student makeStudent({
    String id = 'stu-uuid-1',
    String? classroomId = 'cls-uuid-5a',
    String? classroomCode = 'SE-G5-K7M9',
  }) {
    return Student(
      id: id,
      username: 'aarav_5a',
      name: 'Aarav Sharma',
      classId: 'class_5',
      preferredLanguage: 'en',
      avatarId: 'avatar_owl',
      phoneNumber: '+919876543210',
      schoolName: 'Pragnya School',
      classroomId: classroomId,
      classroomName: 'Class 5A',
      classroomCode: classroomCode,
      createdAt: DateTime.utc(2026, 12, 1),
      lastActiveAt: DateTime.utc(2026, 12, 1, 10),
    );
  }

  Future<void> seedAcademicData(Database targetDb, Student student, {int attemptCount = 2}) async {
    await targetDb.insert('students', student.toMap());
    await targetDb.insert('subjects', {
      'id': 'c05_math',
      'class_id': 'class_5',
      'name': 'Mathematics',
      'name_kn': 'ಗಣಿತ',
      'icon_name': 'calculate',
      'color_hex': '#4F46E5',
      'order_index': 1,
    });
    await targetDb.insert('topics', {
      'id': 'c05_math_ch01',
      'subject_id': 'c05_math',
      'title': 'Fractions',
      'title_kn': 'ಭಿನ್ನರಾಶಿಗಳು',
      'description': 'Fractions',
      'order_index': 1,
    });
    await targetDb.insert('skills', {
      'id': 'skill_1',
      'topic_id': 'c05_math_ch01',
      'name': 'Fractions',
      'name_kn': 'ಭಿನ್ನರಾಶಿಗಳು',
    });
    await targetDb.insert('lessons', {
      'id': 'c05_math_ch01_lesson',
      'topic_id': 'c05_math_ch01',
      'skill_id': 'skill_1',
      'title': 'Fractions Intro',
      'title_kn': 'ಪರಿಚಯ',
      'content_json': '[]',
      'order_index': 1,
    });
    await targetDb.insert('questions', {
      'id': 'c05_math_ch01_q1',
      'topic_id': 'c05_math_ch01',
      'skill_id': 'skill_1',
      'difficulty': 'medium',
      'question_text': '1/2 + 1/2 = ?',
      'question_text_kn': '1/2 + 1/2 = ?',
      'explanation': '1',
      'explanation_kn': '1',
      'hint': 'Add',
      'hint_kn': 'ಕೂಡಿಸಿ',
    });
    await targetDb.insert('lesson_progress', {
      'id': '${student.id}_c05_math_ch01_lesson',
      'student_id': student.id,
      'lesson_id': 'c05_math_ch01_lesson',
      'is_completed': 1,
      'last_slide_index': 4,
      'last_read_at': '2026-12-01T10:15:00Z',
      'completed_at': '2026-12-01T10:15:00Z',
    });
    await targetDb.insert('mastery', {
      'id': '${student.id}_skill_1',
      'student_id': student.id,
      'skill_id': 'skill_1',
      'mastery_probability': 0.68,
      'attempts_count': attemptCount,
      'correct_count': attemptCount,
      'last_updated_at': '2026-12-01T10:20:00Z',
    });
    for (int i = 0; i < attemptCount; i++) {
      await targetDb.insert('attempts', {
        'id': 'attempt-uuid-$i',
        'student_id': student.id,
        'question_id': 'c05_math_ch01_q1',
        'topic_id': 'c05_math_ch01',
        'skill_id': 'skill_1',
        'selected_option_id': 'opt-2',
        'is_correct': 1,
        'difficulty': 'medium',
        'mastery_before': 0.45,
        'mastery_after': 0.68,
        'answered_at': '2026-12-01T10:20:0${i}Z',
        'created_at': '2026-12-01T10:20:0${i}Z',
        'content_class_id': 'class_5',
      });
    }
    await targetDb.insert('sync_queue', {
      'id': 'sq-1',
      'entity_type': 'attempt',
      'entity_id': 'attempt-uuid-0',
      'payload_json': '{}',
      'status': 'pending',
      'created_at': '2026-12-01T10:20:00Z',
    });
  }

  test('Offline QR generation maps SQLite records, preserves attempt UUIDs, excludes credentials, and persists history', () async {
    final student = makeStudent();
    await seedAcademicData(db, student, attemptCount: 2);

    final service = StudentQrSyncService();
    final bundle = await service.generateProgressQr(student: student);

    expect(bundle.assessmentsCount, 2);
    expect(bundle.completedLessonsCount, 1);
    expect(bundle.masteryCount, 1);
    expect(bundle.chunks.isNotEmpty, isTrue);
    expect(bundle.envelope.senderApp, 'shikshaedge_student');
    expect(bundle.envelope.audience, 'teacher');
    expect(bundle.envelope.dataType, QrSyncDataType.studentLearningSync);
    expect(bundle.envelope.verifyIntegrity(), isTrue);

    final assessments = bundle.envelope.records['assessments'] as List;
    expect(assessments[0]['record_id'], 'attempt-uuid-0');
    expect(assessments[0]['mastery_before'], 0.45);
    expect(assessments[0]['mastery_after'], 0.68);

    // Ensure phone number & credentials are completely excluded
    final encodedJson = jsonEncode(bundle.envelope.toJson());
    expect(encodedJson.contains('9876543210'), isFalse);
    expect(QrSyncEnvelope.containsForbiddenKeys(bundle.envelope.records), isFalse);

    // Ensure existing sync_queue is untouched
    final sqRows = await db.query('sync_queue');
    expect(sqRows.length, 1);
    expect(sqRows.first['status'], 'pending');

    // Repeated generation yields identical deterministic operation_ids
    final bundle2 = await service.generateProgressQr(student: student);
    final a1 = (bundle.envelope.records['assessments'] as List)[0]['operation_id'];
    final a2 = (bundle2.envelope.records['assessments'] as List)[0]['operation_id'];
    expect(a1, a2);

    // Persistent transfer history survives
    final history = await QrSyncRepository().getTransferHistory(student.id);
    expect(history.length, 2);
    expect(history.first.status, QrSyncTransferStatus.generated);
  });

  test('Rejects unapproved student without classroom authorization & supports empty progress', () async {
    final unapproved = makeStudent(classroomId: null, classroomCode: null);
    await db.insert('students', unapproved.toMap());
    expect(
      () => StudentQrSyncService().generateProgressQr(student: unapproved),
      throwsA(isA<QrSyncValidationException>()),
    );

    final approvedEmpty = makeStudent(id: 'stu-empty');
    await db.insert('students', approvedEmpty.toMap());
    final bundle = await StudentQrSyncService().generateProgressQr(student: approvedEmpty);
    expect(bundle.totalRecords, 0);
    expect(bundle.chunks.length, greaterThanOrEqualTo(1));
  });

  test('Multi-QR chunking handles out-of-order, duplicate, missing, and corrupted chunks', () async {
    final student = makeStudent();
    await seedAcademicData(db, student, attemptCount: 12);

    final bundle = await StudentQrSyncService().generateProgressQr(
      student: student,
      maxSegmentLength: 200,
    );
    expect(bundle.chunks.length, greaterThan(1));

    // Out-of-order + duplicate chunk reassembly
    final reassembler = QrChunkReassembler();
    final reversed = bundle.chunks.reversed.toList();
    ChunkScanProgress? last;
    for (int i = 0; i < reversed.length; i++) {
      last = reassembler.addRawScan(reversed[i].encode());
      if (i == 0) {
        final dup = reassembler.addRawScan(reversed[i].encode());
        expect(dup.isDuplicateChunk, isTrue);
        expect(dup.missingChunkNumbers.isNotEmpty, isTrue);
      }
    }
    expect(last!.isComplete, isTrue);
    expect(last.completedEnvelope!.syncId, bundle.envelope.syncId);

    // Corrupted chunk checksum
    final badChunk = jsonDecode(bundle.chunks.first.encode()) as Map<String, dynamic>;
    badChunk['payload_segment'] = 'TAMPERED';
    expect(
      () => QrChunkReassembler().addRawScan(jsonEncode(badChunk)),
      throwsA(isA<QrSyncValidationException>()),
    );
  });

  test('Envelope validation rejects expired, unsupported version, and forbidden keys', () {
    final now = DateTime.now().toUtc();
    final expired = QrSyncEnvelope.signed(
      syncId: 's-1',
      senderApp: QrSyncEnvelope.studentAppId,
      senderId: 'stu-1',
      audience: 'teacher',
      createdAt: now.subtract(const Duration(days: 2)),
      expiresAt: now.subtract(const Duration(hours: 1)),
      dataType: QrSyncDataType.studentLearningSync,
      records: const {'student': {'id': 'stu-1'}},
    );
    expect(
      () => expired.validate(
        expectedSenderApp: QrSyncEnvelope.studentAppId,
        expectedAudience: 'teacher',
        expectedDataType: QrSyncDataType.studentLearningSync,
        now: now,
      ),
      throwsA(isA<QrSyncValidationException>()),
    );

    final badVer = QrSyncEnvelope(
      payloadVersion: '9.9',
      schemaVersion: 1,
      syncId: 's-2',
      senderApp: QrSyncEnvelope.studentAppId,
      senderId: 'stu-1',
      audience: 'teacher',
      createdAt: now,
      expiresAt: now.add(const Duration(hours: 1)),
      dataType: QrSyncDataType.studentLearningSync,
      records: const {},
      integritySha256: 'abc',
    );
    expect(
      () => badVer.validate(
        expectedSenderApp: QrSyncEnvelope.studentAppId,
        expectedAudience: 'teacher',
        expectedDataType: QrSyncDataType.studentLearningSync,
        now: now,
      ),
      throwsA(isA<QrSyncValidationException>()),
    );

    final withCreds = QrSyncEnvelope.signed(
      syncId: 's-3',
      senderApp: QrSyncEnvelope.studentAppId,
      senderId: 'stu-1',
      audience: 'teacher',
      createdAt: now,
      expiresAt: now.add(const Duration(hours: 1)),
      dataType: QrSyncDataType.studentLearningSync,
      records: const {'password': 'secret'},
    );
    expect(
      () => withCreds.validate(
        expectedSenderApp: QrSyncEnvelope.studentAppId,
        expectedAudience: 'teacher',
        expectedDataType: QrSyncDataType.studentLearningSync,
        now: now,
      ),
      throwsA(isA<QrSyncValidationException>()),
    );

    // Codec round-trip
    final encoded = QrPayloadCodec.encodeEnvelope(expired);
    final decoded = QrPayloadCodec.decodeEnvelope(
      encoded.encodedPayload,
      expectedEnvelopeSha256: encoded.envelopeSha256,
    );
    expect(decoded.syncId, 's-1');
  });

  test('Teacher QR receiver imports supported updates, deduplicates, and ignores unsupported types', () async {
    final student = makeStudent();
    await db.insert('students', student.toMap());
    await db.insert('classroom_join_requests', {
      'request_id': 'req-1',
      'student_id': student.id,
      'classroom_id': student.classroomId,
      'classroom_name': 'Class 5A',
      'class_id': 'class_5',
      'code': 'SE-G5-K7M9',
      'status': 'pending',
      'requested_at': '2026-12-01T09:00:00Z',
    });

    final now = DateTime.now().toUtc();
    final teacherEnv = QrSyncEnvelope.signed(
      syncId: 't-sync-1',
      senderApp: QrSyncEnvelope.teacherAppId,
      senderId: 'teacher-1',
      audience: 'student',
      classroomId: student.classroomId,
      createdAt: now,
      expiresAt: now.add(const Duration(hours: 12)),
      dataType: QrSyncDataType.teacherClassroomSync,
      records: {
        'classroom': {
          'operation_id': 'op-cls-1',
          'record_id': student.classroomId,
          'classroom_id': student.classroomId,
          'name': 'Math 5A Updated',
          'section': 'B',
          'teacher_name': 'Kartik',
        },
        'join_decisions': [
          {
            'operation_id': 'op-dec-1',
            'request_id': 'req-1',
            'student_id': student.id,
            'status': 'approved',
            'reviewed_at': now.toIso8601String(),
          },
        ],
        'announcements': [
          {'title': 'Unsupported'},
        ],
      },
    );

    final importer = TeacherQrImportService();
    final res1 = await importer.importTeacherEnvelope(envelope: teacherEnv, student: student, now: now);
    expect(res1.appliedClassroomUpdate, isTrue);
    expect(res1.appliedJoinDecisions, 1);
    expect(res1.unsupportedEntries, ['announcements']);

    // Duplicate re-import is skipped
    final res2 = await importer.importTeacherEnvelope(envelope: teacherEnv, student: student, now: now);
    expect(res2.appliedClassroomUpdate, isFalse);
    expect(res2.duplicateSkippedCount, 2);

    // Mismatched classroom is rejected
    final wrongClsEnv = QrSyncEnvelope.signed(
      syncId: 't-sync-2',
      senderApp: QrSyncEnvelope.teacherAppId,
      senderId: 'teacher-1',
      audience: 'student',
      classroomId: 'other-classroom',
      createdAt: now,
      expiresAt: now.add(const Duration(hours: 12)),
      dataType: QrSyncDataType.teacherClassroomSync,
      records: const {},
    );
    expect(
      () => importer.importTeacherEnvelope(envelope: wrongClsEnv, student: student, now: now),
      throwsA(isA<QrSyncValidationException>()),
    );
  });

  test('Non-destructive v8 -> v9 migration adds QR tables while preserving existing attempts and mastery', () async {
    final v8Db = await factory.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(singleInstance: false),
    );
    addTearDown(() async => v8Db.close());
    await DatabaseHelper.instance.createDatabaseForTest(v8Db, 8);
    // Drop QR tables to simulate an existing v8 database
    await v8Db.execute('DROP TABLE IF EXISTS qr_transfer_history');
    await v8Db.execute('DROP TABLE IF EXISTS qr_imported_operations');

    final student = makeStudent(id: 'stu-v8');
    await seedAcademicData(v8Db, student, attemptCount: 1);

    await DatabaseHelper.instance.upgradeDatabaseForTest(v8Db, 8, 9);

    final tables = await v8Db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type='table' AND name IN ('qr_transfer_history', 'qr_imported_operations')",
    );
    expect(tables.length, 2);

    // Existing academic data is preserved untouched
    final attempts = await v8Db.query('attempts', where: 'student_id = ?', whereArgs: [student.id]);
    final mastery = await v8Db.query('mastery', where: 'student_id = ?', whereArgs: [student.id]);
    expect(attempts.length, 1);
    expect(mastery.length, 1);
  });

  test('Single-QR optimization benchmark for 5, 10, 20, 50, and 100 quiz attempts', () async {
    for (final count in [5, 10, 20, 50, 100]) {
      final benchDb = await factory.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(singleInstance: false),
      );
      DatabaseHelper.setTestDatabase(benchDb);
      await DatabaseHelper.instance.createDatabaseForTest(benchDb, 9);

      final stu = makeStudent(id: 'stu-bench-$count');
      await seedAcademicData(benchDb, stu, attemptCount: count);

      final bundle = await StudentQrSyncService().generateProgressQr(student: stu);
      final encoded = QrPayloadCodec.encodeEnvelope(bundle.envelope);
      final maxQrLen = bundle.chunks
          .map((c) => c.encode().length)
          .reduce((a, b) => a > b ? a : b);

      // Verify all chunks share identical sync_id, total_chunks, envelope_sha256
      for (final ch in bundle.chunks) {
        expect(ch.syncId, bundle.envelope.syncId);
        expect(ch.totalChunks, bundle.chunks.length);
        expect(ch.envelopeSha256, encoded.envelopeSha256);
      }

      // Verify teacher reassembler decodes every chunk cleanly
      final reassembler = QrChunkReassembler();
      ChunkScanProgress? last;
      for (final ch in bundle.chunks) {
        last = reassembler.addRawScan(ch.encode());
      }
      expect(last!.isComplete, isTrue);
      expect((last.completedEnvelope!.records['assessments'] as List).length, count);

      if (count <= 10) {
        expect(bundle.chunks.length, 1, reason: '$count attempts should fit in 1 QR');
      }

      // ignore: avoid_print
      print(
        '[QR_BENCH] attempts=$count | rawJsonBytes=${encoded.rawJsonBytesLength} | '
        'gzipBytes=${encoded.compressedBytesLength} | b64Len=${encoded.encodedPayload.length} | '
        'maxQrChars=$maxQrLen | qrCount=${bundle.chunks.length}',
      );

      await benchDb.close();
    }
  });
}
