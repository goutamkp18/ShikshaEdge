import 'dart:convert';

import 'package:shiksha_edge/models/classroom.dart';
import 'package:shiksha_edge/models/student_progress.dart';

class QrTransferPayloadException implements Exception {
  const QrTransferPayloadException(this.message);
  final String message;

  @override
  String toString() => message;
}

class QrProgressTransfer {
  const QrProgressTransfer({
    required this.id,
    required this.teacherId,
    this.classroomId,
    this.studentId,
    required this.studentName,
    this.studentCode,
    this.grade,
    this.bktMasteryScore,
    this.topics = const [],
    required this.rawPayloadJson,
    this.checksum,
    required this.scannedAt,
    this.syncedAt,
    this.syncStatus = RecordSyncStatus.pendingCreate,
  });

  final String id;
  final String teacherId;
  final String? classroomId;
  final String? studentId;
  final String studentName;
  final String? studentCode;
  final int? grade;
  /// 0 - 100 percentage scale
  final double? bktMasteryScore;
  final List<TopicMastery> topics;
  final String rawPayloadJson;
  final String? checksum;
  final DateTime scannedAt;
  final DateTime? syncedAt;
  final RecordSyncStatus syncStatus;

  factory QrProgressTransfer.fromJson(Map<String, dynamic> json) {
    final rawTopics = json['topics_json'] is String
        ? jsonDecode(json['topics_json'] as String)
        : json['topics_json'];
    final topicsList = rawTopics is List
        ? rawTopics
            .whereType<Map<String, dynamic>>()
            .map(TopicMastery.fromJson)
            .toList()
        : <TopicMastery>[];

    return QrProgressTransfer(
      id: json['id'] as String,
      teacherId: (json['teacher_id'] as String?) ?? '',
      classroomId: json['classroom_id'] as String?,
      studentId: json['student_id'] as String?,
      studentName: (json['student_name'] as String?) ?? 'Student',
      studentCode: json['student_code'] as String?,
      grade: (json['grade'] as num?)?.toInt(),
      bktMasteryScore: (json['bkt_mastery_score'] as num?)?.toDouble(),
      topics: topicsList,
      rawPayloadJson: json['payload_json'] is String
          ? json['payload_json'] as String
          : jsonEncode(json['payload_json'] ?? {}),
      checksum: json['checksum'] as String?,
      scannedAt:
          DateTime.tryParse(json['scanned_at']?.toString() ?? '')?.toUtc() ??
              DateTime.now().toUtc(),
      syncedAt:
          DateTime.tryParse(json['synced_at']?.toString() ?? '')?.toUtc(),
      syncStatus: RecordSyncStatus.fromString(json['sync_status'] as String?),
    );
  }

  Map<String, dynamic> toRemoteInsert() {
    return {
      'id': id,
      'teacher_id': teacherId,
      'classroom_id': classroomId,
      'student_id': studentId,
      'student_name': studentName,
      'student_code': studentCode,
      'grade': grade,
      'bkt_mastery_score': bktMasteryScore,
      'topics_json': topics.map((t) => t.toJson()).toList(),
      'payload_json': jsonDecode(rawPayloadJson),
      'checksum': checksum,
      'scanned_at': scannedAt.toIso8601String(),
    };
  }

  Map<String, dynamic> toSqlite() {
    return {
      'id': id,
      'teacher_id': teacherId,
      'classroom_id': classroomId,
      'student_id': studentId,
      'student_name': studentName,
      'student_code': studentCode,
      'grade': grade,
      'bkt_mastery_score': bktMasteryScore,
      'topics_json': jsonEncode(topics.map((t) => t.toJson()).toList()),
      'payload_json': rawPayloadJson,
      'checksum': checksum,
      'scanned_at': scannedAt.toIso8601String(),
      'synced_at': syncedAt?.toIso8601String(),
      'sync_status': syncStatus.value,
    };
  }

  QrProgressTransfer copyWith({
    String? classroomId,
    String? studentId,
    DateTime? syncedAt,
    RecordSyncStatus? syncStatus,
  }) {
    return QrProgressTransfer(
      id: id,
      teacherId: teacherId,
      classroomId: classroomId ?? this.classroomId,
      studentId: studentId ?? this.studentId,
      studentName: studentName,
      studentCode: studentCode,
      grade: grade,
      bktMasteryScore: bktMasteryScore,
      topics: topics,
      rawPayloadJson: rawPayloadJson,
      checksum: checksum,
      scannedAt: scannedAt,
      syncedAt: syncedAt ?? this.syncedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }
}

/// Validates and parses QR payloads exported by the ShikshaEdge Student App.
class QrPayloadParser {
  const QrPayloadParser._();

  static QrProgressTransfer parse({
    required String rawValue,
    required String transferId,
    required String teacherId,
    String? defaultClassroomId,
  }) {
    final trimmed = rawValue.trim();
    if (trimmed.isEmpty) {
      throw const QrTransferPayloadException('Scanned QR code is empty.');
    }

    dynamic decoded;
    try {
      decoded = jsonDecode(trimmed);
    } catch (_) {
      throw const QrTransferPayloadException(
        'Invalid QR format. Expected ShikshaEdge JSON progress payload.',
      );
    }

    if (decoded is! Map<String, dynamic>) {
      throw const QrTransferPayloadException(
        'Invalid QR payload structure.',
      );
    }

    final appTag = decoded['app']?.toString();
    if (appTag != null &&
        appTag.isNotEmpty &&
        appTag.toLowerCase() != 'shikshaedge') {
      throw QrTransferPayloadException(
        'Unsupported QR source "$appTag". Only ShikshaEdge student progress codes are accepted.',
      );
    }

    final studentName = (decoded['student_name'] ??
            decoded['studentName'] ??
            decoded['name'] ??
            '')
        .toString()
        .trim();
    if (studentName.length < 2) {
      throw const QrTransferPayloadException(
        'QR payload is missing a valid student name.',
      );
    }

    final gradeNum = decoded['grade'] == null
        ? null
        : int.tryParse(decoded['grade'].toString());
    if (gradeNum != null && (gradeNum < 3 || gradeNum > 8)) {
      throw QrTransferPayloadException(
        'Unsupported grade "$gradeNum". ShikshaEdge supports Grades 3–8 only.',
      );
    }

    final rawTopics = decoded['topics'];
    final topics = <TopicMastery>[];
    if (rawTopics is List) {
      for (final item in rawTopics) {
        if (item is Map<String, dynamic>) {
          topics.add(TopicMastery.fromJson(item));
        }
      }
    }

    double? masteryPercent;
    final rawOverall = decoded['bkt_mastery_score'] ??
        decoded['overall_mastery'] ??
        decoded['mastery'];
    if (rawOverall != null) {
      final parsed = double.tryParse(rawOverall.toString());
      if (parsed == null || parsed < 0 || parsed > 100) {
        throw const QrTransferPayloadException(
          'Invalid mastery score in QR payload.',
        );
      }
      masteryPercent = parsed <= 1.0 && parsed > 0.0 && topics.isEmpty
          ? parsed * 100.0
          : (parsed <= 1.0 && decoded['mastery_scale'] == '0_1'
              ? parsed * 100.0
              : parsed);
    } else if (topics.isNotEmpty) {
      final avg = topics
              .map((t) => t.masteryProbability * 100.0)
              .reduce((a, b) => a + b) /
          topics.length;
      masteryPercent = double.parse(avg.toStringAsFixed(2));
    }

    final studentId =
        (decoded['student_id'] ?? decoded['studentId'])?.toString().trim();
    final studentCode =
        (decoded['student_code'] ?? decoded['studentCode'])?.toString().trim();
    final classroomId =
        (decoded['classroom_id'] ?? decoded['classroomId'])?.toString().trim();

    return QrProgressTransfer(
      id: transferId,
      teacherId: teacherId,
      classroomId:
          (classroomId != null && classroomId.isNotEmpty)
              ? classroomId
              : defaultClassroomId,
      studentId: (studentId != null && studentId.isNotEmpty) ? studentId : null,
      studentName: studentName,
      studentCode:
          (studentCode != null && studentCode.isNotEmpty) ? studentCode : null,
      grade: gradeNum,
      bktMasteryScore: masteryPercent,
      topics: topics,
      rawPayloadJson: jsonEncode(decoded),
      checksum: decoded['checksum']?.toString(),
      scannedAt: DateTime.now().toUtc(),
      syncStatus: RecordSyncStatus.pendingCreate,
    );
  }
}
