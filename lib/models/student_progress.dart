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
    this.questionId,
    this.topicId,
    this.skillId,
    this.selectedOptionId,
    this.topic,
    this.score,
    this.isCorrect,
    this.difficulty,
    this.masteryBefore,
    this.masteryAfter,
    this.contentClassId,
    this.answeredAt,
    required this.attemptedAt,
    this.createdAt,
    this.syncedAt,
  });

  final String id;
  final String? classroomId;
  final String studentId;
  final String? questionId;
  final String? topicId;
  final String? skillId;
  final String? selectedOptionId;
  final String? topic;
  final double? score;
  final bool? isCorrect;
  final String? difficulty;
  final double? masteryBefore;
  final double? masteryAfter;
  final String? contentClassId;
  final DateTime? answeredAt;
  final DateTime attemptedAt;
  final DateTime? createdAt;
  final DateTime? syncedAt;

  DateTime get effectiveAttemptedAt => answeredAt ?? attemptedAt;

  String get resolvedTopic =>
      (topicId != null && topicId!.trim().isNotEmpty)
          ? topicId!.trim()
          : ((topic != null && topic!.trim().isNotEmpty)
              ? topic!.trim()
              : (skillId ?? 'General'));

  String get resolvedSkill =>
      (skillId != null && skillId!.trim().isNotEmpty)
          ? skillId!.trim()
          : resolvedTopic;

  String get resolvedDifficulty {
    final d = difficulty?.trim().toLowerCase() ?? '';
    if (d == 'easy' || d == 'medium' || d == 'hard') return d;
    return 'medium';
  }

  String get resolvedSubject {
    final q = (questionId ?? '').toLowerCase();
    final t = (topicId ?? topic ?? '').toLowerCase();
    if (q.contains('math') ||
        t.contains('math') ||
        t.contains('fraction') ||
        t.contains('decimal') ||
        t.contains('number') ||
        t.contains('geometry') ||
        t.contains('algebra') ||
        t.contains('division') ||
        t.contains('multipl')) {
      return 'Mathematics';
    }
    if (q.contains('sci') ||
        t.contains('sci') ||
        t.contains('plant') ||
        t.contains('water') ||
        t.contains('force') ||
        t.contains('light')) {
      return 'Science';
    }
    if (q.contains('eng') || t.contains('eng') || t.contains('grammar')) {
      return 'English';
    }
    if (contentClassId != null && contentClassId!.isNotEmpty) {
      return contentClassId!.replaceAll('_', ' ').toUpperCase();
    }
    return 'General';
  }

  factory StudentAttemptRecord.fromJson(Map<String, dynamic> json) {
    final answered =
        DateTime.tryParse(json['answered_at']?.toString() ?? '')?.toUtc();
    final attempted =
        DateTime.tryParse(json['attempted_at']?.toString() ?? '')?.toUtc();
    final created =
        DateTime.tryParse(json['created_at']?.toString() ?? '')?.toUtc();

    return StudentAttemptRecord(
      id: json['id'].toString(),
      classroomId: json['classroom_id']?.toString(),
      studentId: json['student_id'].toString(),
      questionId: json['question_id']?.toString(),
      topicId: json['topic_id']?.toString(),
      skillId: json['skill_id']?.toString(),
      selectedOptionId: json['selected_option_id']?.toString(),
      topic: json['topic']?.toString(),
      score: (json['score'] as num?)?.toDouble(),
      isCorrect: json['is_correct'] == null
          ? null
          : (json['is_correct'] == true || json['is_correct'] == 1),
      difficulty: json['difficulty']?.toString(),
      masteryBefore: (json['mastery_before'] as num?)?.toDouble(),
      masteryAfter: (json['mastery_after'] as num?)?.toDouble(),
      contentClassId: json['content_class_id']?.toString(),
      answeredAt: answered,
      attemptedAt: answered ?? attempted ?? created ?? DateTime.now().toUtc(),
      createdAt: created,
      syncedAt:
          DateTime.tryParse(json['synced_at']?.toString() ?? '')?.toUtc(),
    );
  }

  Map<String, dynamic> toSqlite() {
    return {
      'id': id,
      'classroom_id': classroomId,
      'student_id': studentId,
      'question_id': questionId,
      'topic_id': topicId,
      'skill_id': skillId,
      'selected_option_id': selectedOptionId,
      'topic': resolvedTopic,
      'score': score ??
          (masteryAfter != null ? masteryAfter! * 100.0 : null),
      'is_correct': isCorrect == null ? null : (isCorrect! ? 1 : 0),
      'difficulty': difficulty,
      'mastery_before': masteryBefore,
      'mastery_after': masteryAfter,
      'content_class_id': contentClassId,
      'answered_at': answeredAt?.toIso8601String(),
      'attempted_at': attemptedAt.toIso8601String(),
      'created_at': (createdAt ?? attemptedAt).toIso8601String(),
      'synced_at': syncedAt?.toIso8601String(),
    };
  }
}
