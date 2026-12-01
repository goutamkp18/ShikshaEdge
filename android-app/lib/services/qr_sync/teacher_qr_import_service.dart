import 'package:uuid/uuid.dart';
import '../../core/database/database_helper.dart';
import '../../models/models.dart';
import '../../models/qr_sync_payload.dart';
import '../../models/qr_sync_record.dart';
import '../../models/qr_transfer_result.dart';
import '../../repositories/qr_sync_repository.dart';
import 'qr_validation_service.dart';

/// Isolated receiver for `teacher_classroom_sync` QR payloads.
/// Only applies supported classroom metadata / existing join decision updates
/// and never grants new classroom access or bypasses authoritative approval.
class TeacherQrImportService {
  TeacherQrImportService({
    DatabaseHelper? dbHelper,
    QrSyncRepository? repository,
    QrValidationService? validationService,
  })  : _dbHelper = dbHelper ?? DatabaseHelper.instance,
        _repo = repository ?? QrSyncRepository(),
        _validator = validationService ?? const QrValidationService();

  final DatabaseHelper _dbHelper;
  final QrSyncRepository _repo;
  final QrValidationService _validator;
  final _uuid = const Uuid();

  static const Set<String> _supportedRecordKeys = {
    'classroom',
    'join_decisions',
  };

  Future<TeacherQrImportResult> importTeacherEnvelope({
    required QrSyncEnvelope envelope,
    required Student student,
    DateTime? now,
  }) async {
    final current = (now ?? DateTime.now()).toUtc();
    _validator.validateIncomingTeacherEnvelope(envelope, student: student, now: current);

    final unsupported = <String>[
      for (final k in envelope.records.keys)
        if (!_supportedRecordKeys.contains(k)) k,
    ];

    final db = await _dbHelper.database;
    bool appliedClassroomUpdate = false;
    int appliedJoinDecisions = 0;
    int duplicateSkipped = 0;
    String? classroomName;
    String? classroomCode;
    String? teacherName;

    // 1. Supported classroom metadata update (only for student's already-approved classroom)
    final classroomRaw = envelope.records['classroom'];
    if (classroomRaw is Map) {
      final cMap = Map<String, dynamic>.from(classroomRaw);
      final opId = (cMap['operation_id'] ?? '').toString().trim();
      final recordId = (cMap['record_id'] ?? cMap['classroom_id'] ?? '').toString().trim();
      classroomName = cMap['name']?.toString().trim();
      classroomCode = cMap['classroom_code']?.toString().trim();
      teacherName = cMap['teacher_name']?.toString().trim();
      final section = cMap['section']?.toString().trim();

      if (opId.isNotEmpty && await _repo.hasImportedOperation(opId)) {
        duplicateSkipped++;
      } else if (student.hasApprovedClassroom &&
          student.classroomId == envelope.classroomId &&
          recordId == student.classroomId) {
        await db.update(
          'students',
          {
            if (classroomName != null && classroomName.isNotEmpty) 'classroom_name': classroomName,
            if (section != null) 'classroom_section': section,
            'updated_at': current.toIso8601String(),
          },
          where: 'id = ?',
          whereArgs: [student.id],
        );
        if (opId.isNotEmpty) {
          await _repo.recordImportedOperation(
            operationId: opId,
            syncId: envelope.syncId,
            studentId: student.id,
            recordType: 'classroom',
            recordId: recordId,
          );
        }
        appliedClassroomUpdate = true;
      }
    }

    // 2. Provisional join decision updates for already-existing local requests only
    final decisionsRaw = envelope.records['join_decisions'];
    if (decisionsRaw is List) {
      for (final item in decisionsRaw) {
        if (item is! Map) continue;
        final dMap = Map<String, dynamic>.from(item);
        final opId = (dMap['operation_id'] ?? '').toString().trim();
        final reqId = (dMap['request_id'] ?? dMap['record_id'] ?? '').toString().trim();
        final targetStudentId = (dMap['student_id'] ?? '').toString().trim();
        final status = (dMap['status'] ?? '').toString().trim();
        final reviewedAt = dMap['reviewed_at']?.toString();

        if (targetStudentId != student.id || reqId.isEmpty) continue;
        if (opId.isNotEmpty && await _repo.hasImportedOperation(opId)) {
          duplicateSkipped++;
          continue;
        }

        // Only update an existing local request; never fabricate enrollment or grant access offline
        final updated = await db.update(
          'classroom_join_requests',
          {
            if (status == 'pending' || status == 'approved' || status == 'rejected')
              'status': status,
            if (reviewedAt != null) 'reviewed_at': reviewedAt,
          },
          where: 'request_id = ? AND student_id = ? AND classroom_id = ?',
          whereArgs: [reqId, student.id, envelope.classroomId],
        );
        if (updated > 0) {
          appliedJoinDecisions++;
          if (opId.isNotEmpty) {
            await _repo.recordImportedOperation(
              operationId: opId,
              syncId: envelope.syncId,
              studentId: student.id,
              recordType: 'join_decision',
              recordId: reqId,
            );
          }
        }
      }
    }

    final summaryParts = <String>[
      if (appliedClassroomUpdate) 'Updated classroom metadata (${classroomName ?? envelope.classroomId})',
      if (appliedJoinDecisions > 0) 'Updated $appliedJoinDecisions provisional join status record(s)',
      if (duplicateSkipped > 0) '$duplicateSkipped duplicate operation(s) skipped',
      if (unsupported.isNotEmpty) 'Unsupported types ignored: ${unsupported.join(', ')}',
    ];
    final summary = summaryParts.isEmpty
        ? 'No new supported classroom updates found for your profile.'
        : summaryParts.join(' • ');

    await _repo.saveTransferHistory(
      QrSyncHistoryRecord(
        id: _uuid.v4(),
        syncId: envelope.syncId,
        studentId: student.id,
        direction: 'teacher_to_student',
        counterpartyId: envelope.senderId,
        counterpartyName: teacherName ?? classroomName ?? 'Teacher',
        classroomId: envelope.classroomId,
        dataType: envelope.dataType.value,
        learningRecordsCount: appliedClassroomUpdate ? 1 : 0,
        assessmentRecordsCount: appliedJoinDecisions,
        status: QrSyncTransferStatus.imported,
        summaryMessage: summary,
        createdAt: current,
        expiresAt: envelope.expiresAt,
      ),
    );

    return TeacherQrImportResult(
      syncId: envelope.syncId,
      classroomName: classroomName,
      classroomCode: classroomCode,
      teacherName: teacherName,
      appliedClassroomUpdate: appliedClassroomUpdate,
      appliedJoinDecisions: appliedJoinDecisions,
      duplicateSkippedCount: duplicateSkipped,
      unsupportedEntries: unsupported,
      isProvisional: true,
      summaryMessage: summary,
    );
  }
}
