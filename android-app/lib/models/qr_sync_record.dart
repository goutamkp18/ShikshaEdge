import 'qr_sync_payload.dart';

class QrSyncHistoryRecord {
  const QrSyncHistoryRecord({
    required this.id,
    required this.syncId,
    required this.studentId,
    required this.direction,
    this.counterpartyId,
    this.counterpartyName,
    this.classroomId,
    required this.dataType,
    this.learningRecordsCount = 0,
    this.assessmentRecordsCount = 0,
    this.masteryRecordsCount = 0,
    this.chunkCount = 1,
    required this.status,
    this.summaryMessage,
    required this.createdAt,
    this.expiresAt,
  });

  final String id;
  final String syncId;
  final String studentId;
  final String direction; // 'student_to_teacher' | 'teacher_to_student'
  final String? counterpartyId;
  final String? counterpartyName;
  final String? classroomId;
  final String dataType;
  final int learningRecordsCount;
  final int assessmentRecordsCount;
  final int masteryRecordsCount;
  final int chunkCount;
  final QrSyncTransferStatus status;
  final String? summaryMessage;
  final DateTime createdAt;
  final DateTime? expiresAt;

  int get totalRecords =>
      learningRecordsCount + assessmentRecordsCount + masteryRecordsCount;

  Map<String, dynamic> toSqlite() {
    return {
      'id': id,
      'sync_id': syncId,
      'student_id': studentId,
      'direction': direction,
      'counterparty_id': counterpartyId,
      'counterparty_name': counterpartyName,
      'classroom_id': classroomId,
      'data_type': dataType,
      'learning_records_count': learningRecordsCount,
      'assessment_records_count': assessmentRecordsCount,
      'mastery_records_count': masteryRecordsCount,
      'chunk_count': chunkCount,
      'status': status.value,
      'summary_message': summaryMessage,
      'created_at': createdAt.toUtc().toIso8601String(),
      'expires_at': expiresAt?.toUtc().toIso8601String(),
    };
  }

  factory QrSyncHistoryRecord.fromSqlite(Map<String, dynamic> row) {
    return QrSyncHistoryRecord(
      id: row['id'] as String,
      syncId: row['sync_id'] as String,
      studentId: row['student_id'] as String,
      direction: row['direction'] as String,
      counterpartyId: row['counterparty_id'] as String?,
      counterpartyName: row['counterparty_name'] as String?,
      classroomId: row['classroom_id'] as String?,
      dataType: row['data_type'] as String,
      learningRecordsCount: (row['learning_records_count'] as num?)?.toInt() ?? 0,
      assessmentRecordsCount: (row['assessment_records_count'] as num?)?.toInt() ?? 0,
      masteryRecordsCount: (row['mastery_records_count'] as num?)?.toInt() ?? 0,
      chunkCount: (row['chunk_count'] as num?)?.toInt() ?? 1,
      status: QrSyncTransferStatus.fromString(row['status'] as String?),
      summaryMessage: row['summary_message'] as String?,
      createdAt: DateTime.parse(row['created_at'] as String).toUtc(),
      expiresAt: row['expires_at'] != null
          ? DateTime.tryParse(row['expires_at'] as String)?.toUtc()
          : null,
    );
  }
}
