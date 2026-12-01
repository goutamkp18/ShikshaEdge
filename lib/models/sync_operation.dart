enum SyncEntityType {
  classroom('classroom'),
  student('student'),
  classroomEnrollment('classroom_enrollment'),
  qrTransfer('qr_transfer');

  const SyncEntityType(this.value);
  final String value;

  static SyncEntityType fromString(String raw) {
    return SyncEntityType.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => SyncEntityType.classroom,
    );
  }
}

enum SyncOperationType {
  create('create'),
  update('update'),
  delete('delete');

  const SyncOperationType(this.value);
  final String value;

  static SyncOperationType fromString(String raw) {
    return SyncOperationType.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => SyncOperationType.create,
    );
  }
}

enum QueueItemStatus {
  pending('pending'),
  inProgress('in_progress'),
  completed('completed'),
  failed('failed'),
  conflict('conflict');

  const QueueItemStatus(this.value);
  final String value;

  static QueueItemStatus fromString(String raw) {
    return QueueItemStatus.values.firstWhere(
      (e) => e.value == raw,
      orElse: () => QueueItemStatus.pending,
    );
  }
}

class SyncOperation {
  const SyncOperation({
    required this.id,
    required this.entityType,
    required this.recordId,
    required this.operationType,
    required this.payloadJson,
    required this.userId,
    this.retryCount = 0,
    this.status = QueueItemStatus.pending,
    this.errorDetails,
    this.conflictServerJson,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final SyncEntityType entityType;
  final String recordId;
  final SyncOperationType operationType;
  final String payloadJson;
  final String userId;
  final int retryCount;
  final QueueItemStatus status;
  final String? errorDetails;
  final String? conflictServerJson;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory SyncOperation.fromSqlite(Map<String, dynamic> row) {
    return SyncOperation(
      id: row['id'] as String,
      entityType: SyncEntityType.fromString(row['entity_type'] as String),
      recordId: row['record_id'] as String,
      operationType:
          SyncOperationType.fromString(row['operation_type'] as String),
      payloadJson: row['payload_json'] as String,
      userId: row['user_id'] as String,
      retryCount: (row['retry_count'] as num?)?.toInt() ?? 0,
      status: QueueItemStatus.fromString(row['status'] as String),
      errorDetails: row['error_details'] as String?,
      conflictServerJson: row['conflict_server_json'] as String?,
      createdAt: DateTime.parse(row['created_at'] as String).toUtc(),
      updatedAt: DateTime.parse(row['updated_at'] as String).toUtc(),
    );
  }

  Map<String, dynamic> toSqlite() {
    return {
      'id': id,
      'entity_type': entityType.value,
      'record_id': recordId,
      'operation_type': operationType.value,
      'payload_json': payloadJson,
      'user_id': userId,
      'retry_count': retryCount,
      'status': status.value,
      'error_details': errorDetails,
      'conflict_server_json': conflictServerJson,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}
