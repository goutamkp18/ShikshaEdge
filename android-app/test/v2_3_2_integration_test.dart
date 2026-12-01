import 'dart:convert';
import 'dart:io';
import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shikshaedge/core/routing/app_router.dart';
import 'package:shikshaedge/models/models.dart';
import 'package:shikshaedge/services/adaptive_learning/adaptive_quiz_service.dart';
import 'package:shikshaedge/services/adaptive_learning/bkt_engine.dart';

void main() {
  test('All 5 real v1.2.0 curriculum ZIPs contain expected subjects, chapters, and EN/KN/HI questions', () {
    final expected = {
      'class_03_curriculum_v1.2.0.zip': {'chapters': 26, 'questions': 390},
      'class_04_curriculum_v1.2.0.zip': {'chapters': 12, 'questions': 180},
      'class_05_curriculum_v1.2.0.zip': {'chapters': 12, 'questions': 180},
      'class_06_curriculum_v1.2.0.zip': {'chapters': 11, 'questions': 165},
      'class_07_curriculum_v1.2.0.zip': {'chapters': 11, 'questions': 165},
    };

    for (final entry in expected.entries) {
      final zipFile = File('../final_split_bundles/curriculum/${entry.key}');
      expect(zipFile.existsSync(), isTrue, reason: 'Missing ${zipFile.path}');

      final archive = ZipDecoder().decodeBytes(zipFile.readAsBytesSync());
      final contentEntry = archive.findFile('content.json');
      expect(contentEntry, isNotNull);

      final data = json.decode(utf8.decode(contentEntry!.content as List<int>))
          as Map<String, dynamic>;
      final subjects = (data['subjects'] as List).cast<Map<String, dynamic>>();

      int chapterCount = 0;
      int questionCount = 0;
      for (final s in subjects) {
        final topics = (s['topics'] as List).cast<Map<String, dynamic>>();
        chapterCount += topics.length;
        for (final t in topics) {
          final questions = (t['questions'] as List).cast<Map<String, dynamic>>();
          questionCount += questions.length;
          for (final qMap in questions) {
            final q = Question.fromMap({
              ...qMap,
              'question_text_kn': qMap['question_text_kn'] ?? '',
              'explanation_kn': qMap['explanation_kn'] ?? '',
              'hint_kn': qMap['hint_kn'] ?? '',
            });
            expect(q.localizedQuestion('en'), isNotEmpty);
            expect(q.localizedQuestion('kn'), isNotEmpty);
            expect(q.localizedQuestion('hi'), isNotEmpty);
            expect(q.localizedHint('hi'), isNotEmpty);
            expect(q.localizedExplanation('hi'), isNotEmpty);
          }
        }
      }

      expect(chapterCount, equals(entry.value['chapters']));
      expect(questionCount, equals(entry.value['questions']));
    }
  });

  test('Adaptive difficulty policy never increases difficulty after wrong answer', () {
    const bkt = BktEngine();

    // New student starts at easy
    expect(
      AdaptiveQuizService.selectTargetDifficulty(
        currentMastery: 0.30,
        lastAnswerCorrect: null,
        lastDifficulty: null,
        consecutiveCorrect: 0,
      ),
      equals('easy'),
    );

    // Wrong, wrong, wrong -> stays easy
    double m = 0.30;
    for (int i = 0; i < 3; i++) {
      m = bkt.updateMastery(currentMastery: m, isCorrect: false).updatedMastery;
      expect(
        AdaptiveQuizService.selectTargetDifficulty(
          currentMastery: m,
          lastAnswerCorrect: false,
          lastDifficulty: 'easy',
          consecutiveCorrect: 0,
        ),
        equals('easy'),
      );
    }

    // Hard followed by wrong -> steps down to medium, fallback never includes hard
    expect(
      AdaptiveQuizService.selectTargetDifficulty(
        currentMastery: 0.88,
        lastAnswerCorrect: false,
        lastDifficulty: 'hard',
        consecutiveCorrect: 0,
      ),
      equals('medium'),
    );
    expect(
      AdaptiveQuizService.fallbackOrderForPolicy(
        targetDifficulty: 'medium',
        lastAnswerCorrect: false,
      ),
      isNot(contains('hard')),
    );

    // Medium followed by wrong -> steps down to easy
    expect(
      AdaptiveQuizService.selectTargetDifficulty(
        currentMastery: 0.65,
        lastAnswerCorrect: false,
        lastDifficulty: 'medium',
        consecutiveCorrect: 0,
      ),
      equals('easy'),
    );

    // Easy -> cannot jump straight to hard even if mastery >= 0.85
    expect(
      AdaptiveQuizService.selectTargetDifficulty(
        currentMastery: 0.90,
        lastAnswerCorrect: true,
        lastDifficulty: 'easy',
        consecutiveCorrect: 1,
      ),
      equals('medium'),
    );

    // Sustained correct at high mastery from medium -> allows hard
    expect(
      AdaptiveQuizService.selectTargetDifficulty(
        currentMastery: 0.90,
        lastAnswerCorrect: true,
        lastDifficulty: 'medium',
        consecutiveCorrect: 3,
      ),
      equals('hard'),
    );
  });

  test('Student APK router contains no teacher routes', () {
    final paths = appRouter.configuration.routes
        .map((r) => r.toString())
        .join('\n');
    expect(paths.contains('teacher-requests'), isFalse);
  });
}
