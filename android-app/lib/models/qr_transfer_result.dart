import 'qr_sync_payload.dart';

class StudentQrBundle {
  const StudentQrBundle({
    required this.envelope,
    required this.chunks,
    required this.studentName,
    required this.grade,
    required this.classroomLabel,
    required this.learningProgressCount,
    required this.completedLessonsCount,
    required this.assessmentsCount,
    required this.masteryCount,
  });

  final QrSyncEnvelope envelope;
  final List<QrChunkPacket> chunks;
  final String studentName;
  final int grade;
  final String classroomLabel;
  final int learningProgressCount;
  final int completedLessonsCount;
  final int assessmentsCount;
  final int masteryCount;

  int get totalRecords => learningProgressCount + assessmentsCount + masteryCount;
}

class TeacherQrImportResult {
  const TeacherQrImportResult({
    required this.syncId,
    required this.classroomName,
    required this.classroomCode,
    required this.teacherName,
    required this.appliedClassroomUpdate,
    required this.appliedJoinDecisions,
    required this.duplicateSkippedCount,
    required this.unsupportedEntries,
    required this.isProvisional,
    required this.summaryMessage,
  });

  final String syncId;
  final String? classroomName;
  final String? classroomCode;
  final String? teacherName;
  final bool appliedClassroomUpdate;
  final int appliedJoinDecisions;
  final int duplicateSkippedCount;
  final List<String> unsupportedEntries;
  final bool isProvisional;
  final String summaryMessage;
}
