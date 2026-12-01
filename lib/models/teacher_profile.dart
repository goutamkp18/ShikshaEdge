import 'dart:convert';

enum UserRole {
  pendingTeacher('pending_teacher'),
  teacher('teacher'),
  admin('admin');

  const UserRole(this.value);
  final String value;

  static UserRole fromString(String? raw) {
    switch (raw) {
      case 'admin':
        return UserRole.admin;
      case 'teacher':
        return UserRole.teacher;
      default:
        return UserRole.pendingTeacher;
    }
  }
}

enum ApprovalStatus {
  pending('pending'),
  approved('approved'),
  rejected('rejected'),
  suspended('suspended');

  const ApprovalStatus(this.value);
  final String value;

  static ApprovalStatus fromString(String? raw) {
    switch (raw) {
      case 'approved':
        return ApprovalStatus.approved;
      case 'rejected':
        return ApprovalStatus.rejected;
      case 'suspended':
        return ApprovalStatus.suspended;
      default:
        return ApprovalStatus.pending;
    }
  }
}

class TeacherProfile {
  const TeacherProfile({
    required this.id,
    required this.fullName,
    required this.email,
    required this.schoolName,
    this.schoolLocation,
    this.contactNumber,
    this.district,
    this.state,
    this.schoolType,
    this.gradesTaught = const [],
    this.schoolId,
    required this.role,
    required this.isApproved,
    required this.approvalStatus,
    this.approvedBy,
    this.approvedAt,
    this.rejectedAt,
    this.rejectionReason,
    this.version = 1,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String fullName;
  final String email;
  final String schoolName;
  final String? schoolLocation;
  final String? contactNumber;
  final String? district;
  final String? state;
  final String? schoolType;
  final List<int> gradesTaught;
  final String? schoolId;
  final UserRole role;
  final bool isApproved;
  final ApprovalStatus approvalStatus;
  final String? approvedBy;
  final DateTime? approvedAt;
  final DateTime? rejectedAt;
  final String? rejectionReason;
  final int version;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isAdmin =>
      role == UserRole.admin &&
      isApproved &&
      approvalStatus == ApprovalStatus.approved;

  bool get isApprovedTeacher =>
      role == UserRole.teacher &&
      isApproved &&
      approvalStatus == ApprovalStatus.approved;

  bool get isPending => approvalStatus == ApprovalStatus.pending;

  bool get isRejected =>
      approvalStatus == ApprovalStatus.rejected ||
      approvalStatus == ApprovalStatus.suspended;

  factory TeacherProfile.fromJson(Map<String, dynamic> json) {
    List<int> parseGrades(dynamic raw) {
      if (raw is List) {
        return raw
            .map((e) => int.tryParse(e.toString()))
            .whereType<int>()
            .where((g) => g >= 3 && g <= 8)
            .toList()
          ..sort();
      }
      if (raw is String && raw.isNotEmpty) {
        try {
          final decoded = jsonDecode(raw);
          if (decoded is List) {
            return decoded
                .map((e) => int.tryParse(e.toString()))
                .whereType<int>()
                .where((g) => g >= 3 && g <= 8)
                .toList()
              ..sort();
          }
        } catch (_) {}
      }
      return const [];
    }

    return TeacherProfile(
      id: json['id'] as String,
      fullName: (json['full_name'] as String?) ?? '',
      email: (json['email'] as String?) ?? '',
      schoolName: (json['school_name'] as String?) ?? '',
      schoolLocation: json['school_location'] as String?,
      contactNumber: json['contact_number'] as String?,
      district: json['district'] as String?,
      state: json['state'] as String?,
      schoolType: json['school_type'] as String?,
      gradesTaught: parseGrades(json['grades_taught']),
      schoolId: json['school_id'] as String?,
      role: UserRole.fromString(json['role'] as String?),
      isApproved: json['is_approved'] == true || json['is_approved'] == 1,
      approvalStatus:
          ApprovalStatus.fromString(json['approval_status'] as String?),
      approvedBy: json['approved_by'] as String?,
      approvedAt: _parseDate(json['approved_at']),
      rejectedAt: _parseDate(json['rejected_at']),
      rejectionReason: json['rejection_reason'] as String?,
      version: (json['version'] as num?)?.toInt() ?? 1,
      createdAt: _parseDate(json['created_at']) ?? DateTime.now().toUtc(),
      updatedAt: _parseDate(json['updated_at']) ?? DateTime.now().toUtc(),
    );
  }

  Map<String, dynamic> toSqlite() {
    return {
      'id': id,
      'full_name': fullName,
      'email': email,
      'school_name': schoolName,
      'school_location': schoolLocation,
      'contact_number': contactNumber,
      'district': district,
      'state': state,
      'school_type': schoolType,
      'grades_taught': jsonEncode(gradesTaught),
      'school_id': schoolId,
      'role': role.value,
      'is_approved': isApproved ? 1 : 0,
      'approval_status': approvalStatus.value,
      'approved_by': approvedBy,
      'approved_at': approvedAt?.toIso8601String(),
      'rejected_at': rejectedAt?.toIso8601String(),
      'rejection_reason': rejectionReason,
      'version': version,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  TeacherProfile copyWith({
    String? fullName,
    String? schoolName,
    String? schoolLocation,
    String? contactNumber,
    String? district,
    String? state,
    String? schoolType,
    List<int>? gradesTaught,
    String? schoolId,
    UserRole? role,
    bool? isApproved,
    ApprovalStatus? approvalStatus,
    String? approvedBy,
    DateTime? approvedAt,
    DateTime? rejectedAt,
    String? rejectionReason,
    int? version,
    DateTime? updatedAt,
  }) {
    return TeacherProfile(
      id: id,
      fullName: fullName ?? this.fullName,
      email: email,
      schoolName: schoolName ?? this.schoolName,
      schoolLocation: schoolLocation ?? this.schoolLocation,
      contactNumber: contactNumber ?? this.contactNumber,
      district: district ?? this.district,
      state: state ?? this.state,
      schoolType: schoolType ?? this.schoolType,
      gradesTaught: gradesTaught ?? this.gradesTaught,
      schoolId: schoolId ?? this.schoolId,
      role: role ?? this.role,
      isApproved: isApproved ?? this.isApproved,
      approvalStatus: approvalStatus ?? this.approvalStatus,
      approvedBy: approvedBy ?? this.approvedBy,
      approvedAt: approvedAt ?? this.approvedAt,
      rejectedAt: rejectedAt ?? this.rejectedAt,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      version: version ?? this.version,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static DateTime? _parseDate(dynamic raw) {
    if (raw == null) return null;
    if (raw is DateTime) return raw.toUtc();
    return DateTime.tryParse(raw.toString())?.toUtc();
  }
}
