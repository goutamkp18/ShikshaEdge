import 'package:flutter_test/flutter_test.dart';
import 'package:shiksha_edge/models/student_profile.dart';
import 'package:shiksha_edge/models/student_progress.dart';

void main() {
  group('BKT Mastery Calculator', () {
    test('increases mastery after correct attempts and classifies Peer Mentor',
        () {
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
}
