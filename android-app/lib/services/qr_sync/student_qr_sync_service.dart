import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:uuid/uuid.dart';
import '../../models/models.dart';
import '../../models/qr_sync_payload.dart';
import '../../models/qr_sync_record.dart';
import '../../models/qr_transfer_result.dart';
import '../../repositories/qr_sync_repository.dart';
import 'qr_chunk_service.dart';
import 'qr_validation_service.dart';

/// Builds protocol-compliant `student_learning_sync` envelopes and multi-QR
/// `SE_QR_CHUNK_V1` packets from genuine SQLite records completely offline.
class StudentQrSyncService {
  StudentQrSyncService({
    QrSyncRepository? repository,
    QrValidationService? validationService,
  })  : _repo = repository ?? QrSyncRepository(),
        _validator = validationService ?? const QrValidationService();

  final QrSyncRepository _repo;
  final QrValidationService _validator;
  final _uuid = const Uuid();

  static int parseGrade(String classId) {
    final digits = RegExp(r'\d+').firstMatch(classId)?.group(0);
    return int.tryParse(digits ?? '') ?? 5;
  }

  /// Deterministic UUID-formatted operation ID so repeated QR generation for
  /// identical immutable/unchanged records produces identical operation IDs.
  static String deterministicOperationId(String seed) {
    final hex = sha256.convert(utf8.encode(seed)).toString();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-4${hex.substring(13, 16)}-8${hex.substring(17, 20)}-${hex.substring(20, 32)}';
  }

  Future<StudentQrBundle> generateProgressQr({
    required Student student,
    Duration validity = const Duration(hours: 24),
    int maxSegmentLength = QrChunkService.defaultMaxSegmentLength,
    DateTime? now,
  }) async {
    final classroomId = _validator.requireAuthorizedClassroomId(student);
    final current = (now ?? DateTime.now()).toUtc();
    final expiresAt = current.add(validity);
    final syncId = _uuid.v4();
    final grade = parseGrade(student.classId);

    final attempts = await _repo.getAuthorizedAttempts(student);
    final lessonRows = await _repo.getAuthorizedLessonProgress(student);
    final masteryRows = await _repo.getAuthorizedTopicMastery(student);

    final learningProgress = <Map<String, dynamic>>[];
    int completedLessonsCount = 0;
    for (final row in lessonRows) {
      final recordId = (row['id'] ?? '').toString();
      final lessonId = (row['lesson_id'] ?? '').toString();
      final isCompleted = (row['is_completed'] as num?)?.toInt() == 1;
      if (isCompleted) completedLessonsCount++;
      final completedAt = row['completed_at']?.toString();
      final updatedAt = (row['last_read_at'] ?? completedAt ?? current.toIso8601String()).toString();

      learningProgress.add({
        'operation_id': deterministicOperationId('learning_progress:$recordId:$updatedAt'),
        'record_id': recordId,
        'lesson_id': lessonId,
        'is_completed': isCompleted,
        'last_slide_index': (row['last_slide_index'] as num?)?.toInt() ?? 0,
        if (completedAt != null) 'completed_at': completedAt,
        'updated_at': updatedAt,
      });
    }

    final assessments = <Map<String, dynamic>>[];
    for (final row in attempts) {
      final attemptId = (row['id'] ?? '').toString();
      assessments.add({
        'operation_id': deterministicOperationId('assessment:$attemptId'),
        'record_id': attemptId,
        'question_id': (row['question_id'] ?? '').toString(),
        'topic_id': (row['topic_id'] ?? '').toString(),
        'skill_id': (row['skill_id'] ?? '').toString(),
        'selected_option_id': (row['selected_option_id'] ?? '').toString(),
        'is_correct': (row['is_correct'] as num?)?.toInt() == 1,
        'difficulty': (row['difficulty'] ?? 'medium').toString(),
        'mastery_before': (row['mastery_before'] as num?)?.toDouble() ?? 0.30,
        'mastery_after': (row['mastery_after'] as num?)?.toDouble() ?? 0.30,
        'answered_at': (row['answered_at'] ?? '').toString(),
        'created_at': (row['created_at'] ?? '').toString(),
        'content_class_id': (row['resolved_class_id'] ?? student.classId).toString(),
      });
    }

    final topicMastery = <Map<String, dynamic>>[];
    for (final row in masteryRows) {
      final recordId = (row['id'] ?? '').toString();
      final lastUpdated = (row['last_updated_at'] ?? current.toIso8601String()).toString();
      topicMastery.add({
        'operation_id': deterministicOperationId('topic_mastery:$recordId:$lastUpdated'),
        'record_id': recordId,
        'skill_id': (row['skill_id'] ?? '').toString(),
        'topic': (row['topic_name'] ?? row['skill_id'] ?? 'General').toString(),
        'mastery_probability': (row['mastery_probability'] as num?)?.toDouble() ?? 0.30,
        'attempts_count': (row['attempts_count'] as num?)?.toInt() ?? 0,
        'correct_count': (row['correct_count'] as num?)?.toInt() ?? 0,
        'last_updated_at': lastUpdated,
      });
    }

    // Never include phone_number, passwords, tokens, or keys
    final studentRecord = <String, dynamic>{
      'id': student.id,
      'name': student.name.trim().isNotEmpty ? student.name.trim() : (student.username ?? 'Student'),
      'student_identifier': (student.username != null && student.username!.trim().isNotEmpty)
          ? student.username!.trim()
          : student.id,
      'grade': grade,
      'class_id': student.classId,
      if (student.schoolName != null && student.schoolName!.trim().isNotEmpty)
        'school_name': student.schoolName!.trim(),
      'classroom_id': classroomId,
      if (student.classroomCode != null && student.classroomCode!.trim().isNotEmpty)
        'classroom_code': student.classroomCode!.trim(),
    };

    final envelope = QrSyncEnvelope.signed(
      syncId: syncId,
      senderApp: QrSyncEnvelope.studentAppId,
      senderId: student.id,
      audience: 'teacher',
      schoolName: student.schoolName?.trim().isNotEmpty == true ? student.schoolName!.trim() : null,
      classroomId: classroomId,
      createdAt: current,
      expiresAt: expiresAt,
      dataType: QrSyncDataType.studentLearningSync,
      records: {
        'student': studentRecord,
        'learning_progress': learningProgress,
        'assessments': assessments,
        'topic_mastery': topicMastery,
      },
    );

    final chunks = QrChunkService.splitEnvelope(
      envelope,
      maxSegmentLength: maxSegmentLength,
    );

    final classroomLabel = [
      if ((student.classroomName ?? '').trim().isNotEmpty) student.classroomName!.trim(),
      if ((student.classroomCode ?? '').trim().isNotEmpty) student.classroomCode!.trim(),
    ].join(' • ');

    await _repo.saveTransferHistory(
      QrSyncHistoryRecord(
        id: _uuid.v4(),
        syncId: syncId,
        studentId: student.id,
        direction: 'student_to_teacher',
        counterpartyName: classroomLabel.isNotEmpty ? classroomLabel : classroomId,
        classroomId: classroomId,
        dataType: QrSyncDataType.studentLearningSync.value,
        learningRecordsCount: learningProgress.length,
        assessmentRecordsCount: assessments.length,
        masteryRecordsCount: topicMastery.length,
        chunkCount: chunks.length,
        status: QrSyncTransferStatus.generated,
        summaryMessage:
            'Generated ${chunks.length} QR code(s): ${assessments.length} quiz attempts, ${learningProgress.length} lesson records, ${topicMastery.length} mastery records.',
        createdAt: current,
        expiresAt: expiresAt,
      ),
    );

    return StudentQrBundle(
      envelope: envelope,
      chunks: chunks,
      studentName: studentRecord['name'] as String,
      grade: grade,
      classroomLabel: classroomLabel.isNotEmpty ? classroomLabel : classroomId,
      learningProgressCount: learningProgress.length,
      completedLessonsCount: completedLessonsCount,
      assessmentsCount: assessments.length,
      masteryCount: topicMastery.length,
    );
  }
}
