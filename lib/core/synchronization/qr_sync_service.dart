import 'dart:convert';

import 'package:shiksha_edge/core/local_database/local_database.dart';
import 'package:shiksha_edge/core/synchronization/sync_engine.dart';
import 'package:shiksha_edge/models/classroom.dart';
import 'package:shiksha_edge/models/classroom_join_request.dart';
import 'package:shiksha_edge/models/qr_sync_payload.dart';
import 'package:shiksha_edge/models/student_progress.dart';
import 'package:shiksha_edge/models/sync_operation.dart';
import 'package:shiksha_edge/models/teacher_profile.dart';
import 'package:uuid/uuid.dart';

class TeacherQrBundle {
  const TeacherQrBundle({
    required this.envelope,
    required this.chunks,
    required this.classroom,
  });

  final QrSyncEnvelope envelope;
  final List<QrChunkPacket> chunks;
  final Classroom classroom;
}

class QrSyncService {
  QrSyncService({
    required LocalDatabase localDb,
    required SyncEngine syncEngine,
  })  : _localDb = localDb,
        _syncEngine = syncEngine;

  final LocalDatabase _localDb;
  final SyncEngine _syncEngine;
  final _uuid = const Uuid();

  Future<QrImportSummary> importStudentQrEnvelope({
    required QrSyncEnvelope envelope,
    required TeacherProfile teacher,
  }) async {
    final now = DateTime.now().toUtc();
    final historyId = _uuid.v4();

    try {
      envelope.validate(
        expectedSenderApp: QrSyncEnvelope.studentAppId,
        expectedAudience: 'teacher',
        expectedDataType: QrSyncDataType.studentLearningSync,
        now: now,
      );

      final classroomId = envelope.classroomId?.trim() ?? '';
      if (classroomId.isEmpty) {
        throw const QrSyncValidationException(
          'Student QR payload is missing classroom_id.',
        );
      }

      final classroom = await _localDb.getClassroomById(classroomId);
      if (classroom == null || classroom.teacherId != teacher.id) {
        throw const QrSyncValidationException(
          'Unauthorized classroom: this QR belongs to a classroom you do not manage.',
        );
      }

      if (!_schoolsCompatible(
        teacherSchoolId: classroom.schoolId ?? teacher.schoolId,
        teacherSchoolName: classroom.schoolName ?? teacher.schoolName,
        qrSchoolId: envelope.schoolId,
        qrSchoolName: envelope.schoolName,
      )) {
        throw const QrSyncValidationException(
          'School mismatch: student QR does not belong to this classroom school.',
        );
      }

      final studentRaw = envelope.records['student'];
      if (studentRaw is! Map) {
        throw const QrSyncValidationException(
          'Student QR payload is missing student metadata.',
        );
      }
      final studentMap = Map<String, dynamic>.from(studentRaw);
      final studentId = (studentMap['id'] ?? envelope.senderId).toString().trim();
      if (studentId.isEmpty || studentId != envelope.senderId) {
        throw const QrSyncValidationException(
          'Student identity mismatch between envelope and record.',
        );
      }
      final studentName =
          (studentMap['name'] ?? studentMap['full_name'] ?? 'Student')
              .toString()
              .trim();
      final studentIdentifier = (studentMap['student_identifier'] ??
              studentMap['student_code'] ??
              studentMap['phone_number'])
          ?.toString();

      // If approved students for this classroom are cached locally, enforce membership
      final approvedInClass = await _localDb.getApprovedStudentsForTeacher(
        teacher.id,
        classroomId: classroomId,
      );
      if (approvedInClass.isNotEmpty &&
          !approvedInClass.any((s) => s.id == studentId)) {
        throw QrSyncValidationException(
          '$studentName is not an approved member of ${classroom.name}.',
        );
      }

      final learningRaw = envelope.records['learning_progress'];
      final assessmentsRaw = envelope.records['assessments'];
      final masteryRaw = envelope.records['topic_mastery'];

      final learningList =
          learningRaw is List ? learningRaw : const <dynamic>[];
      final assessmentsList =
          assessmentsRaw is List ? assessmentsRaw : const <dynamic>[];
      final masteryList = masteryRaw is List ? masteryRaw : const <dynamic>[];

      var learningImported = 0;
      var assessmentsImported = 0;
      var duplicateSkipped = 0;
      var invalidCount = 0;

      final queuedLearning = <Map<String, dynamic>>[];
      final queuedAssessments = <Map<String, dynamic>>[];
      final importedMasteries = <TopicMastery>[];

      // 1. Learning progress (completed lessons)
      for (final item in learningList) {
        if (item is! Map) {
          invalidCount++;
          continue;
        }
        final map = Map<String, dynamic>.from(item);
        final opId = (map['operation_id'] ?? '').toString().trim();
        final recordId = (map['record_id'] ?? map['id'] ?? '').toString().trim();
        final lessonId = (map['lesson_id'] ?? '').toString().trim();
        if (opId.isEmpty || recordId.isEmpty || lessonId.isEmpty) {
          invalidCount++;
          continue;
        }
        if (await _localDb.hasQrOperationBeenImported(opId)) {
          duplicateSkipped++;
          continue;
        }

        final updatedAt = DateTime.tryParse(
              (map['updated_at'] ?? map['completed_at'] ?? '').toString(),
            )?.toUtc() ??
            envelope.createdAt;
        final completedAt =
            DateTime.tryParse(map['completed_at']?.toString() ?? '')?.toUtc();
        final isCompleted =
            map['is_completed'] == true || map['is_completed'] == 1;
        final lastSlide = (map['last_slide_index'] as num?)?.toInt() ?? 0;

        await _localDb.upsertLessonProgressIfNewer(
          id: recordId,
          studentId: studentId,
          classroomId: classroomId,
          lessonId: lessonId,
          isCompleted: isCompleted,
          lastSlideIndex: lastSlide,
          completedAt: completedAt,
          updatedAt: updatedAt,
          operationId: opId,
        );
        await _localDb.insertQrImportedOperation(
          operationId: opId,
          syncId: envelope.syncId,
          teacherId: teacher.id,
          studentId: studentId,
          classroomId: classroomId,
          recordType: 'learning_progress',
          recordId: recordId,
          payloadJson: jsonEncode(map),
          status: QrSyncTransferStatus.awaitingInternetSync,
          importedAt: now,
        );
        queuedLearning.add({
          'operation_id': opId,
          'id': recordId,
          'student_id': studentId,
          'classroom_id': classroomId,
          'lesson_id': lessonId,
          'is_completed': isCompleted,
          'last_slide_index': lastSlide,
          'completed_at': completedAt?.toIso8601String(),
          'updated_at': updatedAt.toIso8601String(),
        });
        learningImported++;
      }

      // 2. Assessment results / attempts (read-only import; never modify original)
      for (final item in assessmentsList) {
        if (item is! Map) {
          invalidCount++;
          continue;
        }
        final map = Map<String, dynamic>.from(item);
        final opId = (map['operation_id'] ?? '').toString().trim();
        final recordId = (map['record_id'] ?? map['id'] ?? '').toString().trim();
        final attemptedAt = DateTime.tryParse(
          (map['answered_at'] ?? map['attempted_at'] ?? '').toString(),
        )?.toUtc();
        if (opId.isEmpty || recordId.isEmpty || attemptedAt == null) {
          invalidCount++;
          continue;
        }
        if (await _localDb.hasQrOperationBeenImported(opId)) {
          duplicateSkipped++;
          continue;
        }

        final isCorrect = map['is_correct'] == true || map['is_correct'] == 1;
        final createdAt =
            DateTime.tryParse(map['created_at']?.toString() ?? '')?.toUtc() ??
                attemptedAt;

        await _localDb.insertStudentAttemptIfAbsent(
          id: recordId,
          studentId: studentId,
          classroomId: classroomId,
          questionId: map['question_id']?.toString(),
          topicId: map['topic_id']?.toString(),
          skillId: map['skill_id']?.toString(),
          selectedOptionId: map['selected_option_id']?.toString(),
          isCorrect: isCorrect,
          difficulty: map['difficulty']?.toString(),
          masteryBefore: (map['mastery_before'] as num?)?.toDouble(),
          masteryAfter: (map['mastery_after'] as num?)?.toDouble(),
          attemptedAt: attemptedAt,
          createdAt: createdAt,
          contentClassId: map['content_class_id']?.toString(),
          operationId: opId,
        );
        await _localDb.insertQrImportedOperation(
          operationId: opId,
          syncId: envelope.syncId,
          teacherId: teacher.id,
          studentId: studentId,
          classroomId: classroomId,
          recordType: 'assessment',
          recordId: recordId,
          payloadJson: jsonEncode(map),
          status: QrSyncTransferStatus.awaitingInternetSync,
          importedAt: now,
        );
        queuedAssessments.add({
          'operation_id': opId,
          'id': recordId,
          'student_id': studentId,
          'classroom_id': classroomId,
          'question_id': map['question_id']?.toString(),
          'topic_id': map['topic_id']?.toString(),
          'skill_id': map['skill_id']?.toString(),
          'is_correct': isCorrect,
          'mastery_after': (map['mastery_after'] as num?)?.toDouble(),
          'attempted_at': attemptedAt.toIso8601String(),
        });
        assessmentsImported++;
      }

      // 3. BKT topic/skill mastery updates
      for (final item in masteryList) {
        if (item is! Map) {
          invalidCount++;
          continue;
        }
        final map = Map<String, dynamic>.from(item);
        final opId = (map['operation_id'] ?? '').toString().trim();
        final recordId =
            (map['record_id'] ?? map['id'] ?? map['skill_id'] ?? '')
                .toString()
                .trim();
        if (opId.isEmpty || recordId.isEmpty) {
          invalidCount++;
          continue;
        }
        if (await _localDb.hasQrOperationBeenImported(opId)) {
          duplicateSkipped++;
          continue;
        }

        final mastery = TopicMastery.fromJson({
          'topic': map['topic'] ?? map['skill_id'] ?? 'General',
          'mastery_probability': map['mastery_probability'] ?? 0,
          'attempt_count': map['attempts_count'] ?? map['attempt_count'] ?? 0,
          'correct_count': map['correct_count'] ?? 0,
          'last_attempt_at':
              map['last_updated_at'] ?? map['last_attempt_at'],
        });
        importedMasteries.add(mastery);

        await _localDb.insertQrImportedOperation(
          operationId: opId,
          syncId: envelope.syncId,
          teacherId: teacher.id,
          studentId: studentId,
          classroomId: classroomId,
          recordType: 'topic_mastery',
          recordId: recordId,
          payloadJson: jsonEncode(map),
          status: QrSyncTransferStatus.awaitingInternetSync,
          importedAt: now,
        );
      }

      if (importedMasteries.isNotEmpty) {
        await _localDb.upsertTopicMasteries(
          studentId: studentId,
          classroomId: classroomId,
          topics: importedMasteries,
        );
        final avgMastery = importedMasteries
                .map((m) => m.masteryProbability)
                .reduce((a, b) => a + b) /
            importedMasteries.length;
        final existingStudent = await _localDb.getStudentById(studentId);
        if (existingStudent != null) {
          await _localDb.upsertStudent(
            existingStudent.copyWith(
              overallMastery: avgMastery,
              updatedAt: now,
            ),
          );
        }
      }

      final totalNewOps =
          queuedLearning.length + queuedAssessments.length + importedMasteries.length;
      if (totalNewOps > 0) {
        await _localDb.enqueueSyncOperation(
          SyncOperation(
            id: envelope.syncId,
            entityType: SyncEntityType.qrStudentSync,
            recordId: studentId,
            operationType: SyncOperationType.create,
            payloadJson: jsonEncode({
              'sync_id': envelope.syncId,
              'student_id': studentId,
              'classroom_id': classroomId,
              'school_id': envelope.schoolId ?? classroom.schoolId,
              'learning_progress': queuedLearning,
              'assessments': queuedAssessments,
              'topic_mastery':
                  importedMasteries.map((m) => m.toJson()).toList(),
            }),
            userId: teacher.id,
            createdAt: now,
            updatedAt: now,
          ),
        );
        await _syncEngine.refreshPendingBadge(teacher.id);
      }

      final historyStatus = totalNewOps > 0
          ? QrSyncTransferStatus.awaitingInternetSync
          : QrSyncTransferStatus.imported;

      await _localDb.insertQrSyncHistory(
        QrSyncHistoryItem(
          id: historyId,
          syncId: envelope.syncId,
          teacherId: teacher.id,
          direction: 'student_to_teacher',
          counterpartyId: studentId,
          counterpartyName: studentName,
          classroomId: classroomId,
          dataType: envelope.dataType.value,
          learningRecordsCount: learningImported,
          assessmentRecordsCount: assessmentsImported,
          duplicateSkippedCount: duplicateSkipped,
          invalidCount: invalidCount,
          status: historyStatus,
          createdAt: now,
        ),
      );

      return QrImportSummary(
        historyId: historyId,
        syncId: envelope.syncId,
        studentId: studentId,
        studentName: studentName,
        studentIdentifier: studentIdentifier,
        classroomId: classroomId,
        classroomName: classroom.name,
        learningRecordsReceived: learningImported,
        assessmentRecordsReceived: assessmentsImported,
        alreadyImportedCount: duplicateSkipped,
        invalidRecordsCount: invalidCount,
        awaitingSyncCount: totalNewOps,
      );
    } catch (e) {
      await _localDb.insertQrSyncHistory(
        QrSyncHistoryItem(
          id: historyId,
          syncId: envelope.syncId,
          teacherId: teacher.id,
          direction: 'student_to_teacher',
          counterpartyId: envelope.senderId,
          counterpartyName: 'Invalid / Rejected QR',
          classroomId: envelope.classroomId,
          dataType: envelope.dataType.value,
          status: QrSyncTransferStatus.failed,
          errorDetails: e.toString(),
          createdAt: now,
        ),
      );
      rethrow;
    }
  }

  Future<TeacherQrBundle> generateTeacherQrPayload({
    required TeacherProfile teacher,
    required Classroom classroom,
  }) async {
    if (classroom.teacherId != teacher.id) {
      throw const QrSyncValidationException(
        'Unauthorized: cannot generate QR for a classroom you do not own.',
      );
    }

    final now = DateTime.now().toUtc();
    final syncId = _uuid.v4();
    final joinRequests = await _localDb.getJoinRequestsForTeacher(
      teacher.id,
      classroomId: classroom.id,
    );

    final decisions = joinRequests
        .where((r) =>
            r.status == JoinRequestStatus.approved ||
            r.status == JoinRequestStatus.rejected)
        .map((r) => {
              'operation_id': r.pendingOperationId ?? r.requestId,
              'record_id': r.requestId,
              'request_id': r.requestId,
              'student_id': r.studentId,
              'status': r.status.value,
              'reviewed_at': (r.reviewedAt ?? now).toIso8601String(),
              if (r.rejectionReason != null)
                'rejection_reason': r.rejectionReason,
            })
        .toList();

    final envelope = QrSyncEnvelope.signed(
      syncId: syncId,
      senderApp: QrSyncEnvelope.teacherAppId,
      senderId: teacher.id,
      audience: 'student',
      schoolId: classroom.schoolId ?? teacher.schoolId,
      schoolName: classroom.schoolName ?? teacher.schoolName,
      classroomId: classroom.id,
      createdAt: now,
      expiresAt: now.add(const Duration(days: 7)),
      dataType: QrSyncDataType.teacherClassroomSync,
      records: {
        'classroom': {
          'operation_id': _uuid.v4(),
          'record_id': classroom.id,
          'classroom_id': classroom.id,
          'name': classroom.name,
          'subject': classroom.subject,
          'grade': classroom.grade,
          'class_id': classroom.classId,
          'section': classroom.section,
          'classroom_code': classroom.classroomCode,
          'is_active': classroom.isActive,
          'school_id': classroom.schoolId ?? teacher.schoolId,
          'school_name': classroom.schoolName ?? teacher.schoolName,
          'teacher_id': teacher.id,
          'teacher_name': classroom.teacherName ?? teacher.fullName,
          'updated_at': classroom.updatedAt.toUtc().toIso8601String(),
        },
        'join_decisions': decisions,
      },
    );

    final chunks = QrChunker.splitEnvelope(envelope);

    await _localDb.insertQrSyncHistory(
      QrSyncHistoryItem(
        id: _uuid.v4(),
        syncId: syncId,
        teacherId: teacher.id,
        direction: 'teacher_to_student',
        counterpartyId: classroom.id,
        counterpartyName: classroom.name,
        classroomId: classroom.id,
        dataType: QrSyncDataType.teacherClassroomSync.value,
        learningRecordsCount: 1 + decisions.length,
        status: QrSyncTransferStatus.imported,
        createdAt: now,
      ),
    );

    return TeacherQrBundle(
      envelope: envelope,
      chunks: chunks,
      classroom: classroom,
    );
  }

  bool _schoolsCompatible({
    String? teacherSchoolId,
    String? teacherSchoolName,
    String? qrSchoolId,
    String? qrSchoolName,
  }) {
    if (teacherSchoolId != null &&
        teacherSchoolId.isNotEmpty &&
        qrSchoolId != null &&
        qrSchoolId.isNotEmpty) {
      return teacherSchoolId == qrSchoolId;
    }
    final tName = _norm(teacherSchoolName);
    final qName = _norm(qrSchoolName);
    if (tName.isNotEmpty && qName.isNotEmpty) {
      return tName == qName;
    }
    // If QR omitted optional school fields, classroom ownership check above still applies
    return qrSchoolId == null && qName.isEmpty;
  }

  String _norm(String? raw) {
    if (raw == null) return '';
    return raw.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  }
}
