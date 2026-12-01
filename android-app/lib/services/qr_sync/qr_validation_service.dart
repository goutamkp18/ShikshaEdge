import '../../models/models.dart';
import '../../models/qr_sync_payload.dart';

class QrValidationService {
  const QrValidationService();

  /// Ensures the student has cached approved classroom authorization before
  /// generating an academic progress QR transfer.
  String requireAuthorizedClassroomId(Student student) {
    final classroomId = student.classroomId?.trim() ?? '';
    if (!student.hasApprovedClassroom || classroomId.isEmpty) {
      throw const QrSyncValidationException(
        'Approved classroom membership is required before generating a Progress QR.',
      );
    }
    return classroomId;
  }

  void validateIncomingTeacherEnvelope(
    QrSyncEnvelope envelope, {
    required Student student,
    DateTime? now,
  }) {
    envelope.validate(
      expectedSenderApp: QrSyncEnvelope.teacherAppId,
      expectedAudience: 'student',
      expectedDataType: QrSyncDataType.teacherClassroomSync,
      now: now,
    );

    final envelopeClassroomId = envelope.classroomId?.trim() ?? '';
    final studentClassroomId = student.classroomId?.trim() ?? '';
    if (envelopeClassroomId.isEmpty) {
      throw const QrSyncValidationException(
        'Teacher QR payload is missing classroom_id.',
      );
    }
    if (studentClassroomId.isNotEmpty && envelopeClassroomId != studentClassroomId) {
      throw const QrSyncValidationException(
        'Classroom mismatch: this Teacher QR is for a different classroom.',
      );
    }
  }
}
