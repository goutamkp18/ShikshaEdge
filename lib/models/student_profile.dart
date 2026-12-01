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
    this.grade,
    this.studentCode,
    this.schoolId,
    this.createdByTeacherId,
    this.classroomId,
    this.classroomName,
    this.overallMastery,
    this.version = 1,
    this.syncStatus = RecordSyncStatus.synced,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String fullName;
  final int? grade;
  final String? studentCode;
  final String? schoolId;
  final String? createdByTeacherId;
  final String? classroomId;
  final String? classroomName;
  /// Mastery on 0.0 - 1.0 scale if real progress data exists, else null.
  final double? overallMastery;
  final int version;
  final RecordSyncStatus syncStatus;
  final DateTime createdAt;
  final DateTime updatedAt;

  BktCategory get bktCategory => BktCategory.fromMastery(overallMastery);

  factory StudentProfile.fromJson(Map<String, dynamic> json) {
    return StudentProfile(
      id: json['id'] as String,
      fullName: (json['full_name'] as String?) ?? 'Student',
      grade: (json['grade'] as num?)?.toInt(),
      studentCode: json['student_code'] as String?,
      schoolId: json['school_id'] as String?,
      createdByTeacherId: json['created_by_teacher_id'] as String?,
      classroomId: json['classroom_id'] as String?,
      classroomName: json['classroom_name'] as String?,
      overallMastery: (json['overall_mastery'] as num?)?.toDouble(),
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

  Map<String, dynamic> toRemoteUpsert() {
    return {
      'id': id,
      'full_name': fullName.trim(),
      'grade': grade,
      'student_code': studentCode,
      'school_id': schoolId,
      'created_by_teacher_id': createdByTeacherId,
    };
  }

  Map<String, dynamic> toSqlite() {
    return {
      'id': id,
      'full_name': fullName,
      'grade': grade,
      'student_code': studentCode,
      'school_id': schoolId,
      'created_by_teacher_id': createdByTeacherId,
      'overall_mastery': overallMastery,
      'version': version,
      'sync_status': syncStatus.value,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  StudentProfile copyWith({
    String? fullName,
    int? grade,
    String? studentCode,
    String? schoolId,
    String? classroomId,
    String? classroomName,
    double? overallMastery,
    int? version,
    RecordSyncStatus? syncStatus,
    DateTime? updatedAt,
  }) {
    return StudentProfile(
      id: id,
      fullName: fullName ?? this.fullName,
      grade: grade ?? this.grade,
      studentCode: studentCode ?? this.studentCode,
      schoolId: schoolId ?? this.schoolId,
      createdByTeacherId: createdByTeacherId,
      classroomId: classroomId ?? this.classroomId,
      classroomName: classroomName ?? this.classroomName,
      overallMastery: overallMastery ?? this.overallMastery,
      version: version ?? this.version,
      syncStatus: syncStatus ?? this.syncStatus,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
