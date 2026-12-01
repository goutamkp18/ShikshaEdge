import 'package:shiksha_edge/models/classroom.dart';

enum JoinRequestStatus {
  pending('pending'),
  approved('approved'),
  rejected('rejected'),
  cancelled('cancelled');

  const JoinRequestStatus(this.value);
  final String value;

  static JoinRequestStatus fromString(String? raw) {
    switch (raw) {
      case 'approved':
        return JoinRequestStatus.approved;
      case 'rejected':
        return JoinRequestStatus.rejected;
      case 'cancelled':
        return JoinRequestStatus.cancelled;
      default:
        return JoinRequestStatus.pending;
    }
  }
}

class ClassroomJoinRequest {
  const ClassroomJoinRequest({
    required this.requestId,
    required this.studentId,
    required this.studentName,
    this.studentIdentifier,
    this.studentGrade,
    this.classId,
    this.studentSchoolName,
    this.studentSchoolId,
    this.studentDistrict,
    this.studentState,
    required this.classroomId,
    required this.classroomName,
    this.classroomSection,
    this.classroomCode,
    required this.status,
    required this.requestedAt,
    this.reviewedAt,
    this.rejectionReason,
    this.pendingOperationId,
    this.syncStatus = RecordSyncStatus.synced,
  });

  final String requestId;
  final String studentId;
  final String studentName;
  final String? studentIdentifier;
  final int? studentGrade;
  final String? classId;
  final String? studentSchoolName;
  final String? studentSchoolId;
  final String? studentDistrict;
  final String? studentState;
  final String classroomId;
  final String classroomName;
  final String? classroomSection;
  final String? classroomCode;
  final JoinRequestStatus status;
  final DateTime requestedAt;
  final DateTime? reviewedAt;
  final String? rejectionReason;
  final String? pendingOperationId;
  final RecordSyncStatus syncStatus;

  bool get isAwaitingSync => syncStatus.isPending;

  int? get resolvedGrade {
    if (studentGrade != null) return studentGrade;
    if (classId != null && classId!.startsWith('class_')) {
      return int.tryParse(classId!.replaceFirst('class_', ''));
    }
    return null;
  }

  factory ClassroomJoinRequest.fromJson(Map<String, dynamic> json) {
    final rawClassId = json['class_id'] as String?;
    final parsedGrade = (json['student_grade'] as num?)?.toInt() ??
        (rawClassId != null && rawClassId.startsWith('class_')
            ? int.tryParse(rawClassId.replaceFirst('class_', ''))
            : null);

    return ClassroomJoinRequest(
      requestId: (json['request_id'] ?? json['id']).toString(),
      studentId: (json['student_id'] ?? '').toString(),
      studentName:
          (json['student_name'] ?? json['name'] ?? 'Student').toString(),
      studentIdentifier:
          (json['phone_number'] ?? json['student_identifier'] ?? json['student_code'])
              ?.toString(),
      studentGrade: parsedGrade,
      classId: rawClassId,
      studentSchoolName:
          (json['school_name'] ?? json['student_school_name'])?.toString(),
      studentSchoolId: json['student_school_id']?.toString(),
      studentDistrict: json['district']?.toString(),
      studentState: json['state']?.toString(),
      classroomId: (json['classroom_id'] ?? '').toString(),
      classroomName: (json['classroom_name'] ?? 'Classroom').toString(),
      classroomSection: json['classroom_section']?.toString(),
      classroomCode: json['classroom_code']?.toString(),
      status: JoinRequestStatus.fromString(json['status']?.toString()),
      requestedAt:
          DateTime.tryParse(json['requested_at']?.toString() ?? '')?.toUtc() ??
              DateTime.now().toUtc(),
      reviewedAt:
          DateTime.tryParse(json['reviewed_at']?.toString() ?? '')?.toUtc(),
      rejectionReason: json['rejection_reason']?.toString(),
      pendingOperationId: json['pending_operation_id']?.toString(),
      syncStatus: RecordSyncStatus.fromString(json['sync_status']?.toString()),
    );
  }

  Map<String, dynamic> toSqlite(String teacherId) {
    return {
      'request_id': requestId,
      'teacher_id': teacherId,
      'student_id': studentId,
      'student_name': studentName,
      'student_identifier': studentIdentifier,
      'student_grade': studentGrade,
      'class_id': classId,
      'student_school_name': studentSchoolName,
      'student_school_id': studentSchoolId,
      'district': studentDistrict,
      'state': studentState,
      'classroom_id': classroomId,
      'classroom_name': classroomName,
      'classroom_section': classroomSection,
      'classroom_code': classroomCode,
      'status': status.value,
      'requested_at': requestedAt.toIso8601String(),
      'reviewed_at': reviewedAt?.toIso8601String(),
      'rejection_reason': rejectionReason,
      'pending_operation_id': pendingOperationId,
      'sync_status': syncStatus.value,
    };
  }

  ClassroomJoinRequest copyWith({
    JoinRequestStatus? status,
    DateTime? reviewedAt,
    String? rejectionReason,
    String? pendingOperationId,
    RecordSyncStatus? syncStatus,
  }) {
    return ClassroomJoinRequest(
      requestId: requestId,
      studentId: studentId,
      studentName: studentName,
      studentIdentifier: studentIdentifier,
      studentGrade: studentGrade,
      classId: classId,
      studentSchoolName: studentSchoolName,
      studentSchoolId: studentSchoolId,
      studentDistrict: studentDistrict,
      studentState: studentState,
      classroomId: classroomId,
      classroomName: classroomName,
      classroomSection: classroomSection,
      classroomCode: classroomCode,
      status: status ?? this.status,
      requestedAt: requestedAt,
      reviewedAt: reviewedAt ?? this.reviewedAt,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      pendingOperationId: pendingOperationId ?? this.pendingOperationId,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }
}
