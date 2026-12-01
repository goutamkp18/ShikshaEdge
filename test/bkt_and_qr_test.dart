import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shiksha_edge/models/qr_transfer.dart';
import 'package:shiksha_edge/models/student_profile.dart';
import 'package:shiksha_edge/models/student_progress.dart';

void main() {
  group('BKT Mastery Calculator', () {
    test('increases mastery after correct attempts and classifies Peer Mentor', () {
      var mastery = 0.25;
      for (var i = 0; i < 6; i++) {
        mastery = BktCalculator.updateMastery(
          currentMastery: mastery,
          isCorrect: true,
        );
      }
      expect(mastery, greaterThanOrEqualTo(0.85));
      expect(BktCategory.fromMastery(mastery), BktCategory.peerMentor);
    });

    test('classifies low mastery as Needs Remediation', () {
      final mastery = BktCalculator.updateMastery(
        currentMastery: 0.25,
        isCorrect: false,
      );
      expect(mastery, lessThan(0.50));
      expect(BktCategory.fromMastery(mastery), BktCategory.remediation);
    });

    test('returns noData when mastery is null', () {
      expect(BktCategory.fromMastery(null), BktCategory.noData);
    });
  });

  group('QR Progress Payload Parser', () {
    test('parses valid ShikshaEdge QR JSON payload', () {
      final raw = jsonEncode({
        'app': 'shikshaedge',
        'student_name': 'Ananya Sharma',
        'student_code': 'STU-AB12CD',
        'grade': 6,
        'bkt_mastery_score': 82.5,
        'topics': [
          {
            'topic': 'Fractions',
            'mastery_probability': 0.85,
            'attempt_count': 12,
            'correct_count': 10,
          },
          {
            'topic': 'Decimals',
            'mastery_probability': 0.80,
            'attempt_count': 10,
            'correct_count': 8,
          },
        ],
      });

      final transfer = QrPayloadParser.parse(
        rawValue: raw,
        transferId: 'tr-1',
        teacherId: 'teacher-1',
        defaultClassroomId: 'class-1',
      );

      expect(transfer.studentName, 'Ananya Sharma');
      expect(transfer.grade, 6);
      expect(transfer.bktMasteryScore, 82.5);
      expect(transfer.topics.length, 2);
      expect(transfer.classroomId, 'class-1');
    });

    test('rejects grades outside 3-8', () {
      final raw = jsonEncode({
        'app': 'shikshaedge',
        'student_name': 'Test Student',
        'grade': 10,
      });

      expect(
        () => QrPayloadParser.parse(
          rawValue: raw,
          transferId: 'tr-2',
          teacherId: 'teacher-1',
        ),
        throwsA(isA<QrTransferPayloadException>()),
      );
    });

    test('rejects malformed or non-ShikshaEdge QR payloads', () {
      expect(
        () => QrPayloadParser.parse(
          rawValue: 'not-json',
          transferId: 'tr-3',
          teacherId: 'teacher-1',
        ),
        throwsA(isA<QrTransferPayloadException>()),
      );

      expect(
        () => QrPayloadParser.parse(
          rawValue: jsonEncode({'app': 'other_app', 'student_name': 'Ravi'}),
          transferId: 'tr-4',
          teacherId: 'teacher-1',
        ),
        throwsA(isA<QrTransferPayloadException>()),
      );
    });
  });
}
