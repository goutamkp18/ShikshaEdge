import 'package:shiksha_edge/core/constants/app_constants.dart';
import 'package:shiksha_edge/models/student_profile.dart';

/// Standard Bayesian Knowledge Tracing (BKT) estimator.
///
/// Updates mastery probability P(L_n) given an observed binary correctness
/// outcome using parameters:
/// - P(L0): prior mastery
/// - P(T): probability of learning/transition after an attempt
/// - P(G): probability of guessing correctly without mastery
/// - P(S): probability of slipping on a mastered skill
class BktCalculator {
  const BktCalculator._();

  static double updateMastery({
    required double currentMastery,
    required bool isCorrect,
    double pLearn = AppConstants.bktDefaultLearn,
    double pGuess = AppConstants.bktDefaultGuess,
    double pSlip = AppConstants.bktDefaultSlip,
  }) {
    final pL = currentMastery.clamp(0.001, 0.999);
    final double posterior;
    if (isCorrect) {
      final num = pL * (1.0 - pSlip);
      final den = num + (1.0 - pL) * pGuess;
      posterior = den > 0 ? num / den : pL;
    } else {
      final num = pL * pSlip;
      final den = num + (1.0 - pL) * (1.0 - pGuess);
      posterior = den > 0 ? num / den : pL;
    }

    final nextMastery = posterior + (1.0 - posterior) * pLearn;
    return nextMastery.clamp(0.0, 1.0);
  }

  static double computeTopicMasteryFromAttempts(
    List<StudentAttemptRecord> attempts, {
    double prior = AppConstants.bktDefaultPrior,
  }) {
    if (attempts.isEmpty) return 0.0;
    final sorted = [...attempts]
      ..sort((a, b) => a.attemptedAt.compareTo(b.attemptedAt));
    var pL = prior;
    for (final attempt in sorted) {
      if (attempt.isCorrect != null) {
        pL = updateMastery(currentMastery: pL, isCorrect: attempt.isCorrect!);
      } else if (attempt.score != null) {
        pL = updateMastery(
          currentMastery: pL,
          isCorrect: attempt.score! >= 60.0,
        );
      }
    }
    return pL;
  }
}

class TopicMastery {
  const TopicMastery({
    required this.topic,
    required this.masteryProbability,
    required this.attemptCount,
    required this.correctCount,
    this.lastAttemptAt,
  });

  final String topic;
  /// 0.0 to 1.0
  final double masteryProbability;
  final int attemptCount;
  final int correctCount;
  final DateTime? lastAttemptAt;

  BktCategory get category => BktCategory.fromMastery(masteryProbability);
  int get masteryPercent => (masteryProbability * 100).round().clamp(0, 100);

  factory TopicMastery.fromJson(Map<String, dynamic> json) {
    final rawMastery = (json['mastery_probability'] ??
            json['mastery'] ??
            json['mastery_score'] ??
            0) as num;
    final normalized =
        rawMastery > 1.0 ? (rawMastery / 100.0) : rawMastery.toDouble();
    return TopicMastery(
      topic: (json['topic'] as String?) ?? 'General',
      masteryProbability: normalized.clamp(0.0, 1.0),
      attemptCount: (json['attempt_count'] as num?)?.toInt() ?? 0,
      correctCount: (json['correct_count'] as num?)?.toInt() ?? 0,
      lastAttemptAt:
          DateTime.tryParse(json['last_attempt_at']?.toString() ?? '')?.toUtc(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'topic': topic,
      'mastery_probability': double.parse(masteryProbability.toStringAsFixed(4)),
      'attempt_count': attemptCount,
      'correct_count': correctCount,
      'last_attempt_at': lastAttemptAt?.toIso8601String(),
    };
  }
}

class StudentAttemptRecord {
  const StudentAttemptRecord({
    required this.id,
    this.classroomId,
    required this.studentId,
    this.topic,
    this.score,
    this.isCorrect,
    required this.attemptedAt,
    this.syncedAt,
  });

  final String id;
  final String? classroomId;
  final String studentId;
  final String? topic;
  final double? score;
  final bool? isCorrect;
  final DateTime attemptedAt;
  final DateTime? syncedAt;

  factory StudentAttemptRecord.fromJson(Map<String, dynamic> json) {
    return StudentAttemptRecord(
      id: json['id'] as String,
      classroomId: json['classroom_id'] as String?,
      studentId: json['student_id'] as String,
      topic: json['topic'] as String?,
      score: (json['score'] as num?)?.toDouble(),
      isCorrect: json['is_correct'] == null
          ? null
          : (json['is_correct'] == true || json['is_correct'] == 1),
      attemptedAt:
          DateTime.tryParse(json['attempted_at']?.toString() ?? '')?.toUtc() ??
              DateTime.now().toUtc(),
      syncedAt:
          DateTime.tryParse(json['synced_at']?.toString() ?? '')?.toUtc(),
    );
  }

  Map<String, dynamic> toSqlite() {
    return {
      'id': id,
      'classroom_id': classroomId,
      'student_id': studentId,
      'topic': topic,
      'score': score,
      'is_correct': isCorrect == null ? null : (isCorrect! ? 1 : 0),
      'attempted_at': attemptedAt.toIso8601String(),
      'synced_at': syncedAt?.toIso8601String(),
    };
  }
}
