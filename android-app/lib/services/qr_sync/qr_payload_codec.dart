import 'dart:convert';
import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import '../../models/qr_sync_payload.dart';

class EncodedQrEnvelope {
  const EncodedQrEnvelope({
    required this.encodedPayload,
    required this.envelopeSha256,
    required this.rawJsonBytesLength,
    required this.compressedBytesLength,
  });

  final String encodedPayload;
  final String envelopeSha256;
  final int rawJsonBytesLength;
  final int compressedBytesLength;
}

/// Cross-platform GZIP + Base64URL codec (Android + Web compatible without dart:io).
class QrPayloadCodec {
  const QrPayloadCodec._();

  static const int maxDecodedPayloadBytes = 256 * 1024; // 256 KB safety limit

  static EncodedQrEnvelope encodeEnvelope(QrSyncEnvelope envelope) {
    final jsonBytes = utf8.encode(jsonEncode(envelope.toJson()));
    final envelopeSha = sha256.convert(jsonBytes).toString();
    final compressed = GZipEncoder().encode(jsonBytes);
    final encoded = base64Url.encode(compressed);
    return EncodedQrEnvelope(
      encodedPayload: encoded,
      envelopeSha256: envelopeSha,
      rawJsonBytesLength: jsonBytes.length,
      compressedBytesLength: compressed.length,
    );
  }

  static QrSyncEnvelope decodeEnvelope(
    String encodedPayload, {
    String encoding = 'gzip_b64',
    String? expectedEnvelopeSha256,
  }) {
    final List<int> combined;
    try {
      combined = base64Url.decode(encodedPayload);
    } catch (_) {
      throw const QrSyncValidationException('Corrupted base64url QR payload.');
    }

    final List<int> rawJsonBytes;
    try {
      rawJsonBytes = encoding == 'gzip_b64'
          ? GZipDecoder().decodeBytes(combined)
          : combined;
    } catch (_) {
      throw const QrSyncValidationException('Corrupted compressed QR payload.');
    }

    if (rawJsonBytes.length > maxDecodedPayloadBytes) {
      throw const QrSyncValidationException('QR payload exceeds maximum allowed size.');
    }

    final actualSha = sha256.convert(rawJsonBytes).toString();
    if (expectedEnvelopeSha256 != null &&
        expectedEnvelopeSha256.isNotEmpty &&
        actualSha.toLowerCase() != expectedEnvelopeSha256.toLowerCase()) {
      throw const QrSyncValidationException('Reassembled QR payload checksum mismatch.');
    }

    final dynamic decoded;
    try {
      decoded = jsonDecode(utf8.decode(rawJsonBytes));
    } catch (_) {
      throw const QrSyncValidationException('Reassembled QR payload is not valid JSON.');
    }
    if (decoded is! Map<String, dynamic>) {
      throw const QrSyncValidationException('QR payload must be a JSON object.');
    }
    return QrSyncEnvelope.fromJson(decoded);
  }
}
