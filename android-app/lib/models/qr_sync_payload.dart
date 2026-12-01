import 'dart:convert';
import 'package:crypto/crypto.dart';

enum QrSyncDataType {
  studentLearningSync('student_learning_sync'),
  teacherClassroomSync('teacher_classroom_sync');

  const QrSyncDataType(this.value);
  final String value;

  static QrSyncDataType? fromString(String? raw) {
    for (final t in QrSyncDataType.values) {
      if (t.value == raw) return t;
    }
    return null;
  }
}

enum QrSyncTransferStatus {
  pending('pending', 'Pending'),
  generated('generated', 'Generated (Ready for Teacher)'),
  received('received', 'Received'),
  imported('imported', 'Imported'),
  awaitingInternetSync('awaiting_internet_sync', 'Awaiting Internet Sync'),
  synced('synced', 'Synced'),
  failed('failed', 'Failed');

  const QrSyncTransferStatus(this.value, this.label);
  final String value;
  final String label;

  static QrSyncTransferStatus fromString(String? raw) {
    for (final s in QrSyncTransferStatus.values) {
      if (s.value == raw) return s;
    }
    return QrSyncTransferStatus.pending;
  }
}

class QrSyncValidationException implements Exception {
  const QrSyncValidationException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Versioned, integrity-verified QR payload envelope shared between
/// the Student and Teacher + Admin ShikshaEdge applications.
class QrSyncEnvelope {
  const QrSyncEnvelope({
    this.payloadVersion = currentPayloadVersion,
    this.schemaVersion = currentSchemaVersion,
    required this.syncId,
    required this.senderApp,
    required this.senderId,
    required this.audience,
    this.schoolId,
    this.schoolName,
    this.classroomId,
    required this.createdAt,
    required this.expiresAt,
    required this.dataType,
    required this.records,
    required this.integritySha256,
  });

  static const String currentPayloadVersion = '1.0';
  static const int currentSchemaVersion = 1;
  static const String studentAppId = 'shikshaedge_student';
  static const String teacherAppId = 'shikshaedge_teacher';

  final String payloadVersion;
  final int schemaVersion;
  final String syncId;
  final String senderApp;
  final String senderId;
  final String audience;
  final String? schoolId;
  final String? schoolName;
  final String? classroomId;
  final DateTime createdAt;
  final DateTime expiresAt;
  final QrSyncDataType dataType;
  final Map<String, dynamic> records;
  final String integritySha256;

  static QrSyncEnvelope signed({
    required String syncId,
    required String senderApp,
    required String senderId,
    required String audience,
    String? schoolId,
    String? schoolName,
    String? classroomId,
    required DateTime createdAt,
    required DateTime expiresAt,
    required QrSyncDataType dataType,
    required Map<String, dynamic> records,
  }) {
    final unsigned = QrSyncEnvelope(
      syncId: syncId,
      senderApp: senderApp,
      senderId: senderId,
      audience: audience,
      schoolId: schoolId,
      schoolName: schoolName,
      classroomId: classroomId,
      createdAt: createdAt.toUtc(),
      expiresAt: expiresAt.toUtc(),
      dataType: dataType,
      records: records,
      integritySha256: '',
    );
    final hash = computeIntegrityHash(unsigned.toUnsignedMap());
    return QrSyncEnvelope(
      payloadVersion: unsigned.payloadVersion,
      schemaVersion: unsigned.schemaVersion,
      syncId: unsigned.syncId,
      senderApp: unsigned.senderApp,
      senderId: unsigned.senderId,
      audience: unsigned.audience,
      schoolId: unsigned.schoolId,
      schoolName: unsigned.schoolName,
      classroomId: unsigned.classroomId,
      createdAt: unsigned.createdAt,
      expiresAt: unsigned.expiresAt,
      dataType: unsigned.dataType,
      records: unsigned.records,
      integritySha256: hash,
    );
  }

  Map<String, dynamic> toUnsignedMap() {
    return {
      'payload_version': payloadVersion,
      'schema_version': schemaVersion,
      'sync_id': syncId,
      'sender_app': senderApp,
      'sender_id': senderId,
      'audience': audience,
      if (schoolId != null) 'school_id': schoolId,
      if (schoolName != null) 'school_name': schoolName,
      if (classroomId != null) 'classroom_id': classroomId,
      'created_at': createdAt.toUtc().toIso8601String(),
      'expires_at': expiresAt.toUtc().toIso8601String(),
      'data_type': dataType.value,
      'records': records,
    };
  }

  Map<String, dynamic> toJson() {
    return {
      ...toUnsignedMap(),
      'integrity_sha256': integritySha256,
    };
  }

  factory QrSyncEnvelope.fromJson(Map<String, dynamic> json) {
    final dataType = QrSyncDataType.fromString(json['data_type']?.toString());
    if (dataType == null) {
      throw const QrSyncValidationException('Unsupported QR data_type.');
    }
    final createdAt = DateTime.tryParse(json['created_at']?.toString() ?? '');
    final expiresAt = DateTime.tryParse(json['expires_at']?.toString() ?? '');
    if (createdAt == null || expiresAt == null) {
      throw const QrSyncValidationException('QR payload missing valid timestamps.');
    }
    final recordsRaw = json['records'];
    if (recordsRaw is! Map) {
      throw const QrSyncValidationException('QR payload records must be a JSON object.');
    }

    return QrSyncEnvelope(
      payloadVersion: (json['payload_version'] ?? '').toString(),
      schemaVersion: (json['schema_version'] as num?)?.toInt() ?? 0,
      syncId: (json['sync_id'] ?? '').toString(),
      senderApp: (json['sender_app'] ?? '').toString(),
      senderId: (json['sender_id'] ?? '').toString(),
      audience: (json['audience'] ?? '').toString(),
      schoolId: json['school_id']?.toString(),
      schoolName: json['school_name']?.toString(),
      classroomId: json['classroom_id']?.toString(),
      createdAt: createdAt.toUtc(),
      expiresAt: expiresAt.toUtc(),
      dataType: dataType,
      records: Map<String, dynamic>.from(recordsRaw),
      integritySha256: (json['integrity_sha256'] ?? '').toString(),
    );
  }

  bool verifyIntegrity() {
    if (integritySha256.isEmpty) return false;
    final expected = computeIntegrityHash(toUnsignedMap());
    return expected.toLowerCase() == integritySha256.toLowerCase();
  }

  void validate({
    required String expectedSenderApp,
    required String expectedAudience,
    required QrSyncDataType expectedDataType,
    DateTime? now,
  }) {
    final current = (now ?? DateTime.now()).toUtc();
    if (payloadVersion != currentPayloadVersion) {
      throw QrSyncValidationException('Unsupported payload version "$payloadVersion".');
    }
    if (schemaVersion != currentSchemaVersion) {
      throw QrSyncValidationException('Unsupported schema version "$schemaVersion".');
    }
    if (syncId.trim().isEmpty || senderId.trim().isEmpty) {
      throw const QrSyncValidationException('QR payload missing sync_id or sender_id.');
    }
    if (senderApp != expectedSenderApp) {
      throw QrSyncValidationException(
        'Invalid sender app "$senderApp". Expected "$expectedSenderApp".',
      );
    }
    if (audience != expectedAudience) {
      throw QrSyncValidationException(
        'Invalid audience "$audience". Expected "$expectedAudience".',
      );
    }
    if (dataType != expectedDataType) {
      throw QrSyncValidationException('Unexpected data_type "${dataType.value}".');
    }
    if (createdAt.isAfter(current.add(const Duration(minutes: 10)))) {
      throw const QrSyncValidationException('QR payload creation timestamp is in the future.');
    }
    if (!expiresAt.isAfter(current)) {
      throw const QrSyncValidationException('QR payload has expired.');
    }
    if (containsForbiddenKeys(records)) {
      throw const QrSyncValidationException(
        'QR payload rejected: contains forbidden credential or sensitive fields.',
      );
    }
    if (!verifyIntegrity()) {
      throw const QrSyncValidationException(
        'QR integrity verification failed (checksum mismatch).',
      );
    }
  }

  static bool containsForbiddenKeys(dynamic value) {
    const forbidden = {
      'password',
      'password_hash',
      'access_token',
      'refresh_token',
      'service_role_key',
      'service_role',
      'jwt',
      'phone_number',
      'elevenlabs_api_key',
      'api_key',
    };
    if (value is Map) {
      for (final entry in value.entries) {
        final k = entry.key.toString().toLowerCase();
        if (forbidden.contains(k)) return true;
        if (containsForbiddenKeys(entry.value)) return true;
      }
    } else if (value is List) {
      for (final item in value) {
        if (containsForbiddenKeys(item)) return true;
      }
    }
    return false;
  }

  static String computeIntegrityHash(Map<String, dynamic> map) {
    final canonical = jsonEncode(_canonicalize(map));
    return sha256.convert(utf8.encode(canonical)).toString();
  }

  static dynamic _canonicalize(dynamic value) {
    if (value is Map) {
      final sortedKeys = value.keys.map((k) => k.toString()).toList()..sort();
      return {
        for (final k in sortedKeys) k: _canonicalize(value[k]),
      };
    }
    if (value is List) {
      return value.map(_canonicalize).toList();
    }
    return value;
  }
}

/// A single QR code chunk (`SE_QR_CHUNK_V1`) for multi-QR transfer.
class QrChunkPacket {
  const QrChunkPacket({
    required this.syncId,
    required this.chunkNumber,
    required this.totalChunks,
    required this.payloadSegment,
    required this.segmentSha256,
    required this.envelopeSha256,
    this.encoding = 'gzip_b64',
  });

  static const String magic = 'SE_QR_CHUNK_V1';

  final String syncId;
  final int chunkNumber; // 1-based
  final int totalChunks;
  final String payloadSegment;
  final String segmentSha256;
  final String envelopeSha256;
  final String encoding; // 'gzip_b64' or 'plain_b64'

  Map<String, dynamic> toJson() {
    return {
      'chunk_magic': magic,
      'sync_id': syncId,
      'chunk_number': chunkNumber,
      'total_chunks': totalChunks,
      'encoding': encoding,
      'payload_segment': payloadSegment,
      'segment_sha256': segmentSha256,
      'envelope_sha256': envelopeSha256,
    };
  }

  String encode() => jsonEncode(toJson());

  factory QrChunkPacket.fromJson(Map<String, dynamic> json) {
    if (json['chunk_magic'] != magic) {
      throw const QrSyncValidationException('Invalid QR chunk header.');
    }
    final syncId = (json['sync_id'] ?? '').toString();
    final chunkNumber = (json['chunk_number'] as num?)?.toInt() ?? 0;
    final totalChunks = (json['total_chunks'] as num?)?.toInt() ?? 0;
    final segment = (json['payload_segment'] ?? '').toString();
    final segHash = (json['segment_sha256'] ?? '').toString();
    final envHash = (json['envelope_sha256'] ?? '').toString();
    final encoding = (json['encoding'] ?? 'gzip_b64').toString();

    if (syncId.isEmpty ||
        chunkNumber < 1 ||
        totalChunks < 1 ||
        chunkNumber > totalChunks ||
        segment.isEmpty) {
      throw const QrSyncValidationException('Malformed QR chunk metadata.');
    }

    final actualSegHash = sha256.convert(utf8.encode(segment)).toString();
    if (actualSegHash.toLowerCase() != segHash.toLowerCase()) {
      throw const QrSyncValidationException('QR chunk integrity check failed.');
    }

    return QrChunkPacket(
      syncId: syncId,
      chunkNumber: chunkNumber,
      totalChunks: totalChunks,
      payloadSegment: segment,
      segmentSha256: segHash,
      envelopeSha256: envHash,
      encoding: encoding,
    );
  }
}

class ChunkScanProgress {
  const ChunkScanProgress({
    required this.syncId,
    required this.receivedCount,
    required this.totalChunks,
    required this.missingChunkNumbers,
    required this.isDuplicateChunk,
    this.completedEnvelope,
  });

  final String syncId;
  final int receivedCount;
  final int totalChunks;
  final List<int> missingChunkNumbers;
  final bool isDuplicateChunk;
  final QrSyncEnvelope? completedEnvelope;

  bool get isComplete => completedEnvelope != null;
  String get progressLabel => '$receivedCount of $totalChunks QR codes scanned.';
}
