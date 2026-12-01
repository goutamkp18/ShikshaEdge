import 'dart:convert';
import 'package:crypto/crypto.dart';
import '../../models/qr_sync_payload.dart';
import 'qr_payload_codec.dart';

/// Splits envelopes into `SE_QR_CHUNK_V1` chunks and reassembles scanned chunks
/// out-of-order with duplicate, checksum, and size-limit enforcement.
class QrChunkService {
  const QrChunkService._();

  static const int defaultMaxSegmentLength = 1900;
  static const int maxAllowedChunks = 100;

  static List<QrChunkPacket> splitEnvelope(
    QrSyncEnvelope envelope, {
    int maxSegmentLength = defaultMaxSegmentLength,
  }) {
    final encoded = QrPayloadCodec.encodeEnvelope(envelope);
    final payload = encoded.encodedPayload;

    final segments = <String>[];
    for (var i = 0; i < payload.length; i += maxSegmentLength) {
      final end = (i + maxSegmentLength < payload.length)
          ? i + maxSegmentLength
          : payload.length;
      segments.add(payload.substring(i, end));
    }
    if (segments.isEmpty) segments.add('');

    if (segments.length > maxAllowedChunks) {
      throw QrSyncValidationException(
        'Transfer requires ${segments.length} QR chunks, exceeding limit of $maxAllowedChunks.',
      );
    }

    final total = segments.length;
    return [
      for (var i = 0; i < total; i++)
        QrChunkPacket(
          syncId: envelope.syncId,
          chunkNumber: i + 1,
          totalChunks: total,
          payloadSegment: segments[i],
          segmentSha256: sha256.convert(utf8.encode(segments[i])).toString(),
          envelopeSha256: encoded.envelopeSha256,
        ),
    ];
  }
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
      throw const QrSyncValidationException('Scanned QR is not valid ShikshaEdge JSON.');
    }
    if (decoded is! Map<String, dynamic>) {
      throw const QrSyncValidationException('Scanned QR must be a JSON object.');
    }

    // Direct single-QR raw envelope support
    if (decoded.containsKey('payload_version') && decoded.containsKey('records')) {
      final env = QrSyncEnvelope.fromJson(decoded);
      return ChunkScanProgress(
        syncId: env.syncId,
        receivedCount: 1,
        totalChunks: 1,
        missingChunkNumbers: const [],
        isDuplicateChunk: false,
        completedEnvelope: env,
      );
    }

    final packet = QrChunkPacket.fromJson(decoded);
    if (packet.totalChunks > QrChunkService.maxAllowedChunks) {
      throw QrSyncValidationException(
        'QR chunk count ${packet.totalChunks} exceeds maximum allowed (${QrChunkService.maxAllowedChunks}).',
      );
    }

    if (_activeSyncId == null) {
      _activeSyncId = packet.syncId;
      _totalChunks = packet.totalChunks;
      _expectedEnvelopeSha = packet.envelopeSha256;
      _encoding = packet.encoding;
    } else if (_activeSyncId != packet.syncId) {
      throw const QrSyncValidationException(
        'Scanned chunk belongs to a different QR transfer. Reset to start a new scan.',
      );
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

    final buffer = StringBuffer();
    for (var i = 1; i <= _totalChunks; i++) {
      final seg = _segments[i];
      if (seg == null) {
        throw QrSyncValidationException('Missing QR chunk $i.');
      }
      buffer.write(seg);
    }

    final envelope = QrPayloadCodec.decodeEnvelope(
      buffer.toString(),
      encoding: _encoding,
      expectedEnvelopeSha256: _expectedEnvelopeSha,
    );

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
