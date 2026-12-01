import 'dart:convert';
import 'dart:io';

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
/// the Student and Teacher ShikshaEdge applications.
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
      throw const QrSyncValidationException(
          'QR payload missing valid timestamps.');
    }
    final recordsRaw = json['records'];
    if (recordsRaw is! Map) {
      throw const QrSyncValidationException(
          'QR payload records must be a JSON object.');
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
      throw QrSyncValidationException(
        'Unsupported payload version "$payloadVersion".',
      );
    }
    if (schemaVersion != currentSchemaVersion) {
      throw QrSyncValidationException(
        'Unsupported schema version "$schemaVersion".',
      );
    }
    if (syncId.trim().isEmpty || senderId.trim().isEmpty) {
      throw const QrSyncValidationException(
        'QR payload missing sync_id or sender_id.',
      );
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
      throw QrSyncValidationException(
        'Unexpected data_type "${dataType.value}".',
      );
    }
    if (createdAt.isAfter(current.add(const Duration(minutes: 10)))) {
      throw const QrSyncValidationException(
        'QR payload creation timestamp is in the future.',
      );
    }
    if (!expiresAt.isAfter(current)) {
      throw const QrSyncValidationException(
        'QR payload has expired. Please generate a fresh QR code.',
      );
    }
    if (_containsForbiddenKeys(records)) {
      throw const QrSyncValidationException(
        'QR payload rejected: contains forbidden credential fields.',
      );
    }
    if (!verifyIntegrity()) {
      throw const QrSyncValidationException(
        'QR integrity verification failed (checksum mismatch).',
      );
    }
  }

  static bool _containsForbiddenKeys(dynamic value) {
    const forbidden = {
      'password',
      'password_hash',
      'access_token',
      'refresh_token',
      'service_role_key',
      'service_role',
      'jwt',
    };
    if (value is Map) {
      for (final entry in value.entries) {
        final k = entry.key.toString().toLowerCase();
        if (forbidden.contains(k)) return true;
        if (_containsForbiddenKeys(entry.value)) return true;
      }
    } else if (value is List) {
      for (final item in value) {
        if (_containsForbiddenKeys(item)) return true;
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

/// A single QR code chunk for multi-QR transfer of large payloads.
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
      throw const QrSyncValidationException(
          'QR chunk integrity check failed.');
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

class QrChunker {
  const QrChunker._();

  static List<QrChunkPacket> splitEnvelope(
    QrSyncEnvelope envelope, {
    int maxSegmentLength = 480,
  }) {
    final jsonBytes = utf8.encode(jsonEncode(envelope.toJson()));
    final envelopeSha = sha256.convert(jsonBytes).toString();
    final compressed = gzip.encode(jsonBytes);
    final encoded = base64Url.encode(compressed);

    final segments = <String>[];
    for (var i = 0; i < encoded.length; i += maxSegmentLength) {
      final end = (i + maxSegmentLength < encoded.length)
          ? i + maxSegmentLength
          : encoded.length;
      segments.add(encoded.substring(i, end));
    }
    if (segments.isEmpty) segments.add('');

    final total = segments.length;
    return [
      for (var i = 0; i < total; i++)
        QrChunkPacket(
          syncId: envelope.syncId,
          chunkNumber: i + 1,
          totalChunks: total,
          payloadSegment: segments[i],
          segmentSha256: sha256.convert(utf8.encode(segments[i])).toString(),
          envelopeSha256: envelopeSha,
        ),
    ];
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
  String get progressLabel =>
      '$receivedCount of $totalChunks QR codes scanned.';
}

class QrChunkReassembler {
  String? _activeSyncId;
  int _totalChunks = 0;
  String? _expectedEnvelopeSha;
  String _encoding = 'gzip_b64';
  final Map<int, String> _segments = {};

  int get receivedCount => _segments.length;
  int get totalChunks => _totalChunks;
  String? get activeSyncId => _activeSyncId;

  List<int> get missingChunkNumbers {
    if (_totalChunks <= 0) return const [];
    return [
      for (var i = 1; i <= _totalChunks; i++)
        if (!_segments.containsKey(i)) i,
    ];
  }

  void reset() {
    _activeSyncId = null;
    _totalChunks = 0;
    _expectedEnvelopeSha = null;
    _encoding = 'gzip_b64';
    _segments.clear();
  }

  ChunkScanProgress addRawScan(String rawValue) {
    final trimmed = rawValue.trim();
    if (trimmed.isEmpty) {
      throw const QrSyncValidationException('Empty QR code scanned.');
    }

    dynamic decoded;
    try {
      decoded = jsonDecode(trimmed);
    } catch (_) {
      throw const QrSyncValidationException(
          'Scanned QR is not valid ShikshaEdge JSON.');
    }

    if (decoded is! Map) {
      throw const QrSyncValidationException('Invalid QR payload format.');
    }
    final map = Map<String, dynamic>.from(decoded);

    // Support direct single-QR envelope without chunk wrapper
    if (map['chunk_magic'] != QrChunkPacket.magic) {
      final envelope = QrSyncEnvelope.fromJson(map);
      return ChunkScanProgress(
        syncId: envelope.syncId,
        receivedCount: 1,
        totalChunks: 1,
        missingChunkNumbers: const [],
        isDuplicateChunk: false,
        completedEnvelope: envelope,
      );
    }

    final packet = QrChunkPacket.fromJson(map);

    if (_activeSyncId == null) {
      _activeSyncId = packet.syncId;
      _totalChunks = packet.totalChunks;
      _expectedEnvelopeSha = packet.envelopeSha256;
      _encoding = packet.encoding;
    } else {
      if (packet.syncId != _activeSyncId ||
          packet.totalChunks != _totalChunks ||
          packet.envelopeSha256 != _expectedEnvelopeSha) {
        throw const QrSyncValidationException(
          'Scanned QR belongs to a different transfer. Reset scanner to start a new transfer.',
        );
      }
    }

    if (_segments.containsKey(packet.chunkNumber)) {
      return ChunkScanProgress(
        syncId: packet.syncId,
        receivedCount: _segments.length,
        totalChunks: _totalChunks,
        missingChunkNumbers: missingChunkNumbers,
        isDuplicateChunk: true,
      );
    }

    _segments[packet.chunkNumber] = packet.payloadSegment;

    if (_segments.length < _totalChunks) {
      return ChunkScanProgress(
        syncId: packet.syncId,
        receivedCount: _segments.length,
        totalChunks: _totalChunks,
        missingChunkNumbers: missingChunkNumbers,
        isDuplicateChunk: false,
      );
    }

    // Reassemble all chunks in 1..totalChunks order
    final buffer = StringBuffer();
    for (var i = 1; i <= _totalChunks; i++) {
      final seg = _segments[i];
      if (seg == null) {
        throw QrSyncValidationException('Missing QR chunk $i.');
      }
      buffer.write(seg);
    }

    final combined = base64Url.decode(buffer.toString());
    final rawJsonBytes =
        _encoding == 'gzip_b64' ? gzip.decode(combined) : combined;
    final actualSha = sha256.convert(rawJsonBytes).toString();
    if (_expectedEnvelopeSha != null &&
        _expectedEnvelopeSha!.isNotEmpty &&
        actualSha.toLowerCase() != _expectedEnvelopeSha!.toLowerCase()) {
      throw const QrSyncValidationException(
        'Reassembled QR payload checksum mismatch.',
      );
    }

    final envelopeMap =
        jsonDecode(utf8.decode(rawJsonBytes)) as Map<String, dynamic>;
    final envelope = QrSyncEnvelope.fromJson(envelopeMap);

    return ChunkScanProgress(
      syncId: packet.syncId,
      receivedCount: _segments.length,
      totalChunks: _totalChunks,
      missingChunkNumbers: const [],
      isDuplicateChunk: false,
      completedEnvelope: envelope,
    );
  }
}

class QrImportSummary {
  const QrImportSummary({
    required this.historyId,
    required this.syncId,
    required this.studentId,
    required this.studentName,
    this.studentIdentifier,
    this.classroomId,
    this.classroomName,
    required this.learningRecordsReceived,
    required this.assessmentRecordsReceived,
    required this.alreadyImportedCount,
    required this.invalidRecordsCount,
    required this.awaitingSyncCount,
  });

  final String historyId;
  final String syncId;
  final String studentId;
  final String studentName;
  final String? studentIdentifier;
  final String? classroomId;
  final String? classroomName;
  final int learningRecordsReceived;
  final int assessmentRecordsReceived;
  final int alreadyImportedCount;
  final int invalidRecordsCount;
  final int awaitingSyncCount;
}

class QrSyncHistoryItem {
  const QrSyncHistoryItem({
    required this.id,
    required this.syncId,
    required this.teacherId,
    required this.direction,
    required this.counterpartyId,
    required this.counterpartyName,
    this.classroomId,
    required this.dataType,
    this.learningRecordsCount = 0,
    this.assessmentRecordsCount = 0,
    this.duplicateSkippedCount = 0,
    this.invalidCount = 0,
    required this.status,
    this.errorDetails,
    required this.createdAt,
    this.syncedAt,
  });

  final String id;
  final String syncId;
  final String teacherId;
  final String direction; // 'student_to_teacher' | 'teacher_to_student'
  final String counterpartyId;
  final String counterpartyName;
  final String? classroomId;
  final String dataType;
  final int learningRecordsCount;
  final int assessmentRecordsCount;
  final int duplicateSkippedCount;
  final int invalidCount;
  final QrSyncTransferStatus status;
  final String? errorDetails;
  final DateTime createdAt;
  final DateTime? syncedAt;

  int get totalRecords => learningRecordsCount + assessmentRecordsCount;

  factory QrSyncHistoryItem.fromSqlite(Map<String, dynamic> row) {
    return QrSyncHistoryItem(
      id: row['id'] as String,
      syncId: row['sync_id'] as String,
      teacherId: row['teacher_id'] as String,
      direction: row['direction'] as String,
      counterpartyId: row['counterparty_id'] as String,
      counterpartyName: row['counterparty_name'] as String,
      classroomId: row['classroom_id'] as String?,
      dataType: row['data_type'] as String,
      learningRecordsCount:
          (row['learning_records_count'] as num?)?.toInt() ?? 0,
      assessmentRecordsCount:
          (row['assessment_records_count'] as num?)?.toInt() ?? 0,
      duplicateSkippedCount:
          (row['duplicate_skipped_count'] as num?)?.toInt() ?? 0,
      invalidCount: (row['invalid_count'] as num?)?.toInt() ?? 0,
      status: QrSyncTransferStatus.fromString(row['status'] as String?),
      errorDetails: row['error_details'] as String?,
      createdAt: DateTime.parse(row['created_at'] as String).toUtc(),
      syncedAt: row['synced_at'] != null
          ? DateTime.tryParse(row['synced_at'] as String)?.toUtc()
          : null,
    );
  }

  Map<String, dynamic> toSqlite() {
    return {
      'id': id,
      'sync_id': syncId,
      'teacher_id': teacherId,
      'direction': direction,
      'counterparty_id': counterpartyId,
      'counterparty_name': counterpartyName,
      'classroom_id': classroomId,
      'data_type': dataType,
      'learning_records_count': learningRecordsCount,
      'assessment_records_count': assessmentRecordsCount,
      'duplicate_skipped_count': duplicateSkippedCount,
      'invalid_count': invalidCount,
      'status': status.value,
      'error_details': errorDetails,
      'created_at': createdAt.toUtc().toIso8601String(),
      'synced_at': syncedAt?.toUtc().toIso8601String(),
    };
  }
}
