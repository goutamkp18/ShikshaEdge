import 'package:shiksha_edge/core/constants/app_constants.dart';
import 'package:shiksha_edge/models/classroom.dart';

enum BktCategory {
  remediation('Needs Remediation'),
  onTrack('On Track'),
  peerMentor('Peer Mentor'),
  noData('No Progress Data');

  const BktCategory(this.label);
  final String label;

  static BktCategory fromMastery(double? mastery01) {
    if (mastery01 == null) return BktCategory.noData;
    if (mastery01 < AppConstants.bktRemediationThreshold) {
      return BktCategory.remediation;
    }
    if (mastery01 >= AppConstants.bktPeerMentorThreshold) {
      return BktCategory.peerMentor;
    }
    return BktCategory.onTrack;
  }
}

class StudentProfile {
  const StudentProfile({
    required this.id,
    required this.fullName,
    this.username,
    this.grade,
    this.classId,
    this.studentCode,
    this.phoneNumber,
    this.schoolName,
    this.schoolId,
    this.classroomId,
    this.classroomName,
    this.overallMastery,
    this.lastActiveAt,
    this.version = 1,
    this.syncStatus = RecordSyncStatus.synced,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String fullName;
  final String? username;
  final int? grade;
  final String? classId;
  final String? studentCode;
  final String? phoneNumber;
  final String? schoolName;
  final String? schoolId;
  final String? classroomId;
  final String? classroomName;
  final double? overallMastery;
  final DateTime? lastActiveAt;
  final int version;
  final RecordSyncStatus syncStatus;
  final DateTime createdAt;
  final DateTime updatedAt;

  BktCategory get bktCategory => BktCategory.fromMastery(overallMastery);

  factory StudentProfile.fromJson(Map<String, dynamic> json) {
    final rawClassId = json['class_id'] as String?;
    final parsedGrade = (json['grade'] as num?)?.toInt() ??
        (rawClassId != null && rawClassId.startsWith('class_')
            ? int.tryParse(rawClassId.replaceFirst('class_', ''))
            : null);

    final rawFullName = (json['full_name'] as String?)?.trim();
    final rawName = (json['name'] as String?)?.trim();
    final rawUsername = (json['username'] as String?)?.trim();
    final resolvedName = (rawFullName != null && rawFullName.isNotEmpty)
        ? rawFullName
        : ((rawName != null && rawName.isNotEmpty)
            ? rawName
            : ((rawUsername != null && rawUsername.isNotEmpty)
                ? rawUsername
                : 'Student'));

    return StudentProfile(
      id: json['id'] as String,
      fullName: resolvedName,
      username: rawUsername,
      grade: parsedGrade,
      classId: rawClassId,
      studentCode: json['student_code'] as String?,
      phoneNumber: json['phone_number'] as String?,
      schoolName: json['school_name'] as String?,
      schoolId: json['school_id'] as String?,
      classroomId: json['classroom_id'] as String?,
      classroomName: json['classroom_name'] as String?,
      overallMastery: (json['overall_mastery'] as num?)?.toDouble(),
      lastActiveAt:
          DateTime.tryParse(json['last_active_at']?.toString() ?? '')?.toUtc(),
      version: (json['version'] as num?)?.toInt() ?? 1,
      syncStatus: RecordSyncStatus.fromString(json['sync_status'] as String?),
      createdAt:
          DateTime.tryParse(json['created_at']?.toString() ?? '')?.toUtc() ??
              DateTime.now().toUtc(),
      updatedAt:
          DateTime.tryParse(json['updated_at']?.toString() ?? '')?.toUtc() ??
              DateTime.now().toUtc(),
    );
  }

  Map<String, dynamic> toSqlite() {
    return {
      'id': id,
      'full_name': fullName,
      'username': username,
      'grade': grade,
      'class_id': classId,
      'student_code': studentCode,
      'phone_number': phoneNumber,
      'school_name': schoolName,
      'school_id': schoolId,
      'overall_mastery': overallMastery,
      'last_active_at': lastActiveAt?.toIso8601String(),
      'version': version,
      'sync_status': syncStatus.value,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  StudentProfile copyWith({
    String? fullName,
    String? username,
    int? grade,
    String? classId,
    String? studentCode,
    String? phoneNumber,
    String? schoolName,
    String? schoolId,
    String? classroomId,
    String? classroomName,
    double? overallMastery,
    DateTime? lastActiveAt,
    int? version,
    RecordSyncStatus? syncStatus,
    DateTime? updatedAt,
  }) {
    return StudentProfile(
      id: id,
      fullName: fullName ?? this.fullName,
      username: username ?? this.username,
      grade: grade ?? this.grade,
      classId: classId ?? this.classId,
      studentCode: studentCode ?? this.studentCode,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      schoolName: schoolName ?? this.schoolName,
      schoolId: schoolId ?? this.schoolId,
      classroomId: classroomId ?? this.classroomId,
      classroomName: classroomName ?? this.classroomName,
      overallMastery: overallMastery ?? this.overallMastery,
      lastActiveAt: lastActiveAt ?? this.lastActiveAt,
      version: version ?? this.version,
      syncStatus: syncStatus ?? this.syncStatus,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
