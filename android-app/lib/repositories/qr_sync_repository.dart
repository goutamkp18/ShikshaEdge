import '../core/database/database_helper.dart';
import '../models/models.dart';
import '../models/qr_sync_record.dart';

/// Reads actual academic records from SQLite and persists isolated QR transfer metadata.
class QrSyncRepository {
  QrSyncRepository({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _dbHelper;

  Future<List<Map<String, dynamic>>> getAuthorizedAttempts(Student student) async {
    final db = await _dbHelper.database;
    return db.rawQuery('''
      SELECT
        a.id,
        a.student_id,
        a.question_id,
        a.topic_id,
        a.skill_id,
        a.selected_option_id,
        a.is_correct,
        a.difficulty,
        a.mastery_before,
        a.mastery_after,
        a.answered_at,
        a.created_at,
        COALESCE(a.content_class_id, s.class_id) AS resolved_class_id
      FROM attempts a
      LEFT JOIN topics t ON t.id = a.topic_id
      LEFT JOIN subjects s ON s.id = t.subject_id
      WHERE a.student_id = ?
        AND a.question_id NOT LIKE 'q_%'
        AND COALESCE(a.content_class_id, s.class_id, ?) = ?
      ORDER BY a.answered_at ASC
    ''', [student.id, student.classId, student.classId]);
  }

  Future<List<Map<String, dynamic>>> getAuthorizedLessonProgress(Student student) async {
    final db = await _dbHelper.database;
    return db.rawQuery('''
      SELECT
        lp.id,
        lp.student_id,
        lp.lesson_id,
        lp.is_completed,
        lp.last_slide_index,
        lp.last_read_at,
        lp.completed_at
      FROM lesson_progress lp
      LEFT JOIN lessons l ON l.id = lp.lesson_id
      LEFT JOIN topics t ON t.id = l.topic_id
      LEFT JOIN subjects s ON s.id = t.subject_id
      WHERE lp.student_id = ?
        AND lp.lesson_id NOT LIKE 'lesson_%'
        AND COALESCE(s.class_id, ?) = ?
      ORDER BY COALESCE(lp.last_read_at, lp.completed_at, '') ASC
    ''', [student.id, student.classId, student.classId]);
  }

  Future<List<Map<String, dynamic>>> getAuthorizedTopicMastery(Student student) async {
    final db = await _dbHelper.database;
    return db.rawQuery('''
      SELECT
        m.id,
        m.student_id,
        m.skill_id,
        m.mastery_probability,
        m.attempts_count,
        m.correct_count,
        m.last_updated_at,
        COALESCE(t.title, sk.name, m.skill_id) AS topic_name,
        t.id AS topic_id
      FROM mastery m
      LEFT JOIN skills sk ON sk.id = m.skill_id
      LEFT JOIN topics t ON t.id = sk.topic_id
      LEFT JOIN subjects s ON s.id = t.subject_id
      WHERE m.student_id = ?
        AND COALESCE(s.class_id, ?) = ?
      ORDER BY m.last_updated_at ASC
    ''', [student.id, student.classId, student.classId]);
  }

  Future<bool> hasImportedOperation(String operationId) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'qr_imported_operations',
      columns: ['operation_id'],
      where: 'operation_id = ?',
      whereArgs: [operationId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<void> recordImportedOperation({
    required String operationId,
    required String syncId,
    required String studentId,
    required String recordType,
    required String recordId,
  }) async {
    final db = await _dbHelper.database;
    await db.rawInsert('''
      INSERT OR IGNORE INTO qr_imported_operations
        (operation_id, sync_id, student_id, record_type, record_id, imported_at)
      VALUES (?, ?, ?, ?, ?, ?)
    ''', [
      operationId,
      syncId,
      studentId,
      recordType,
      recordId,
      DateTime.now().toUtc().toIso8601String(),
    ]);
  }

  Future<void> saveTransferHistory(QrSyncHistoryRecord record) async {
    final db = await _dbHelper.database;
    await db.rawInsert('''
      INSERT OR REPLACE INTO qr_transfer_history (
        id, sync_id, student_id, direction, counterparty_id, counterparty_name,
        classroom_id, data_type, learning_records_count, assessment_records_count,
        mastery_records_count, chunk_count, status, summary_message, created_at, expires_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    ''', [
      record.id,
      record.syncId,
      record.studentId,
      record.direction,
      record.counterpartyId,
      record.counterpartyName,
      record.classroomId,
      record.dataType,
      record.learningRecordsCount,
      record.assessmentRecordsCount,
      record.masteryRecordsCount,
      record.chunkCount,
      record.status.value,
      record.summaryMessage,
      record.createdAt.toUtc().toIso8601String(),
      record.expiresAt?.toUtc().toIso8601String(),
    ]);
  }

  Future<List<QrSyncHistoryRecord>> getTransferHistory(String studentId, {int limit = 30}) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'qr_transfer_history',
      where: 'student_id = ?',
      whereArgs: [studentId],
      orderBy: 'created_at DESC',
      limit: limit,
    );
    return rows.map(QrSyncHistoryRecord.fromSqlite).toList();
  }

  Future<QrSyncHistoryRecord?> getLatestByDirection(String studentId, String direction) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'qr_transfer_history',
      where: 'student_id = ? AND direction = ?',
      whereArgs: [studentId, direction],
      orderBy: 'created_at DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return QrSyncHistoryRecord.fromSqlite(rows.first);
  }
}
