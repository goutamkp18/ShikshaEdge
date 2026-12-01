enum RecordSyncStatus {
  synced('synced'),
  pendingCreate('pending_create'),
  pendingUpdate('pending_update'),
  pendingDelete('pending_delete'),
  conflict('conflict');

  const RecordSyncStatus(this.value);
  final String value;

  bool get isPending => this != RecordSyncStatus.synced;

  static RecordSyncStatus fromString(String? raw) {
    switch (raw) {
      case 'pending_create':
        return RecordSyncStatus.pendingCreate;
      case 'pending_update':
        return RecordSyncStatus.pendingUpdate;
      case 'pending_delete':
        return RecordSyncStatus.pendingDelete;
      case 'conflict':
        return RecordSyncStatus.conflict;
      default:
        return RecordSyncStatus.synced;
    }
  }
}

class Classroom {
  const Classroom({
    required this.id,
    required this.teacherId,
    this.schoolId,
    this.schoolName,
    this.teacherName,
    required this.name,
    required this.grade,
    this.subject,
    this.section,
    required this.academicYear,
    this.description,
    required this.classroomCode,
    this.status = 'active',
    this.isActive = true,
    this.archivedAt,
    this.deletedAt,
    this.version = 1,
    this.syncStatus = RecordSyncStatus.synced,
    this.studentCount = 0,
    this.pendingRequestCount = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String teacherId;
  final String? schoolId;
  final String? schoolName;
  final String? teacherName;
  final String name;
  final int grade;
  final String? subject;
  final String? section;
  final String academicYear;
  final String? description;
  final String classroomCode;
  final String status;
  final bool isActive;
  final DateTime? archivedAt;
  final DateTime? deletedAt;
  final int version;
  final RecordSyncStatus syncStatus;
  final int studentCount;
  final int pendingRequestCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  String get classId => 'class_$grade';
  bool get isDeleted =>
      syncStatus == RecordSyncStatus.pendingDelete || deletedAt != null;

  factory Classroom.fromJson(Map<String, dynamic> json) {
    final rawClassId = json['class_id'] as String?;
    final parsedGrade = (json['grade'] as num?)?.toInt() ??
        (rawClassId != null && rawClassId.startsWith('class_')
            ? int.tryParse(rawClassId.replaceFirst('class_', ''))
            : null) ??
        3;
    final rawStatus = (json['status'] as String?) ?? 'active';
    final rawActive = json['is_active'];
    final activeBool = rawActive == null
        ? rawStatus == 'active'
        : (rawActive == true || rawActive == 1);

    return Classroom(
      id: json['id'] as String,
      teacherId: (json['teacher_id'] as String?) ?? '',
      schoolId: json['school_id'] as String?,
      schoolName: json['school_name'] as String?,
      teacherName: json['teacher_name'] as String?,
      name: (json['name'] as String?) ?? '',
      grade: parsedGrade,
      subject: json['subject'] as String?,
      section: json['section'] as String?,
      academicYear: (json['academic_year'] as String?) ?? '2026-27',
      description: json['description'] as String?,
      classroomCode:
          (json['classroom_code'] as String?) ?? (json['code'] as String?) ?? '',
      status: rawStatus,
      isActive: activeBool,
      archivedAt: _parseDate(json['archived_at']),
      deletedAt: _parseDate(json['deleted_at']),
      version: (json['version'] as num?)?.toInt() ?? 1,
      syncStatus: RecordSyncStatus.fromString(json['sync_status'] as String?),
      studentCount: (json['student_count'] as num?)?.toInt() ?? 0,
      pendingRequestCount:
          (json['pending_request_count'] as num?)?.toInt() ?? 0,
      createdAt: _parseDate(json['created_at']) ?? DateTime.now().toUtc(),
      updatedAt: _parseDate(json['updated_at']) ?? DateTime.now().toUtc(),
    );
  }

  Map<String, dynamic> toRemoteInsert() {
    return {
      'id': id,
      'teacher_id': teacherId,
      if (schoolId != null) 'school_id': schoolId,
      if (schoolName != null && schoolName!.trim().isNotEmpty)
        'school_name': schoolName!.trim(),
      if (teacherName != null && teacherName!.trim().isNotEmpty)
        'teacher_name': teacherName!.trim(),
      'name': name.trim(),
      'grade': grade,
      'class_id': classId,
      'subject': subject?.trim().isEmpty == true ? null : subject?.trim(),
      'section': section?.trim().isEmpty == true ? null : section?.trim(),
      'academic_year': academicYear.trim(),
      'description':
          description?.trim().isEmpty == true ? null : description?.trim(),
      'classroom_code': classroomCode,
      'code': classroomCode,
      'status': status,
      'is_active': isActive,
    };
  }

  Map<String, dynamic> toRemoteUpdate() {
    return {
      'name': name.trim(),
      'grade': grade,
      'class_id': classId,
      'subject': subject?.trim().isEmpty == true ? null : subject?.trim(),
      'section': section?.trim().isEmpty == true ? null : section?.trim(),
      'academic_year': academicYear.trim(),
      'description':
          description?.trim().isEmpty == true ? null : description?.trim(),
      'status': status,
      'is_active': isActive,
      'archived_at': archivedAt?.toIso8601String(),
      'deleted_at': deletedAt?.toIso8601String(),
    };
  }

  Map<String, dynamic> toSqlite() {
    return {
      'id': id,
      'teacher_id': teacherId,
      'school_id': schoolId,
      'school_name': schoolName,
      'teacher_name': teacherName,
      'name': name,
      'grade': grade,
      'subject': subject,
      'section': section,
      'academic_year': academicYear,
      'description': description,
      'classroom_code': classroomCode,
      'status': status,
      'is_active': isActive ? 1 : 0,
      'archived_at': archivedAt?.toIso8601String(),
      'deleted_at': deletedAt?.toIso8601String(),
      'version': version,
      'sync_status': syncStatus.value,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  Classroom copyWith({
    String? schoolId,
    String? schoolName,
    String? teacherName,
    String? name,
    int? grade,
    String? subject,
    String? section,
    String? academicYear,
    String? description,
    String? classroomCode,
    String? status,
    bool? isActive,
    DateTime? archivedAt,
    DateTime? deletedAt,
    int? version,
    RecordSyncStatus? syncStatus,
    int? studentCount,
    int? pendingRequestCount,
    DateTime? updatedAt,
  }) {
    return Classroom(
      id: id,
      teacherId: teacherId,
      schoolId: schoolId ?? this.schoolId,
      schoolName: schoolName ?? this.schoolName,
      teacherName: teacherName ?? this.teacherName,
      name: name ?? this.name,
      grade: grade ?? this.grade,
      subject: subject ?? this.subject,
      section: section ?? this.section,
      academicYear: academicYear ?? this.academicYear,
      description: description ?? this.description,
      classroomCode: classroomCode ?? this.classroomCode,
      status: status ?? this.status,
      isActive: isActive ?? this.isActive,
      archivedAt: archivedAt ?? this.archivedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      version: version ?? this.version,
      syncStatus: syncStatus ?? this.syncStatus,
      studentCount: studentCount ?? this.studentCount,
      pendingRequestCount: pendingRequestCount ?? this.pendingRequestCount,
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
