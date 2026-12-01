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
    required this.name,
    required this.grade,
    this.section,
    required this.academicYear,
    this.description,
    required this.classroomCode,
    this.status = 'active',
    this.archivedAt,
    this.deletedAt,
    this.version = 1,
    this.syncStatus = RecordSyncStatus.synced,
    this.studentCount = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String teacherId;
  final String name;
  final int grade;
  final String? section;
  final String academicYear;
  final String? description;
  final String classroomCode;
  final String status;
  final DateTime? archivedAt;
  final DateTime? deletedAt;
  final int version;
  final RecordSyncStatus syncStatus;
  final int studentCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isDeleted => syncStatus == RecordSyncStatus.pendingDelete || deletedAt != null;

  factory Classroom.fromJson(Map<String, dynamic> json) {
    return Classroom(
      id: json['id'] as String,
      teacherId: (json['teacher_id'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      grade: (json['grade'] as num?)?.toInt() ?? 3,
      section: json['section'] as String?,
      academicYear: (json['academic_year'] as String?) ?? '2026-27',
      description: json['description'] as String?,
      classroomCode: (json['classroom_code'] as String?) ?? '',
      status: (json['status'] as String?) ?? 'active',
      archivedAt: _parseDate(json['archived_at']),
      deletedAt: _parseDate(json['deleted_at']),
      version: (json['version'] as num?)?.toInt() ?? 1,
      syncStatus: RecordSyncStatus.fromString(json['sync_status'] as String?),
      studentCount: (json['student_count'] as num?)?.toInt() ?? 0,
      createdAt: _parseDate(json['created_at']) ?? DateTime.now().toUtc(),
      updatedAt: _parseDate(json['updated_at']) ?? DateTime.now().toUtc(),
    );
  }

  Map<String, dynamic> toRemoteInsert() {
    return {
      'id': id,
      'teacher_id': teacherId,
      'name': name.trim(),
      'grade': grade,
      'section': section?.trim().isEmpty == true ? null : section?.trim(),
      'academic_year': academicYear.trim(),
      'description':
          description?.trim().isEmpty == true ? null : description?.trim(),
      'classroom_code': classroomCode,
      'status': status,
    };
  }

  Map<String, dynamic> toRemoteUpdate() {
    return {
      'name': name.trim(),
      'grade': grade,
      'section': section?.trim().isEmpty == true ? null : section?.trim(),
      'academic_year': academicYear.trim(),
      'description':
          description?.trim().isEmpty == true ? null : description?.trim(),
      'status': status,
      'archived_at': archivedAt?.toIso8601String(),
      'deleted_at': deletedAt?.toIso8601String(),
    };
  }

  Map<String, dynamic> toSqlite() {
    return {
      'id': id,
      'teacher_id': teacherId,
      'name': name,
      'grade': grade,
      'section': section,
      'academic_year': academicYear,
      'description': description,
      'classroom_code': classroomCode,
      'status': status,
      'archived_at': archivedAt?.toIso8601String(),
      'deleted_at': deletedAt?.toIso8601String(),
      'version': version,
      'sync_status': syncStatus.value,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  Classroom copyWith({
    String? name,
    int? grade,
    String? section,
    String? academicYear,
    String? description,
    String? classroomCode,
    String? status,
    DateTime? archivedAt,
    DateTime? deletedAt,
    int? version,
    RecordSyncStatus? syncStatus,
    int? studentCount,
    DateTime? updatedAt,
  }) {
    return Classroom(
      id: id,
      teacherId: teacherId,
      name: name ?? this.name,
      grade: grade ?? this.grade,
      section: section ?? this.section,
      academicYear: academicYear ?? this.academicYear,
      description: description ?? this.description,
      classroomCode: classroomCode ?? this.classroomCode,
      status: status ?? this.status,
      archivedAt: archivedAt ?? this.archivedAt,
      deletedAt: deletedAt ?? this.deletedAt,
      version: version ?? this.version,
      syncStatus: syncStatus ?? this.syncStatus,
      studentCount: studentCount ?? this.studentCount,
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
