import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import '../../core/database/database_helper.dart';
import '../../models/models.dart';
import 'bkt_engine.dart';

class AdaptiveQuizService {
  final DatabaseHelper _dbHelper;
  final BktEngine _bktEngine;
  final Uuid _uuid = const Uuid();

  AdaptiveQuizService({
    DatabaseHelper? dbHelper,
    BktEngine? bktEngine,
  })  : _dbHelper = dbHelper ?? DatabaseHelper.instance,
        _bktEngine = bktEngine ?? const BktEngine();

  /// Retrieve current mastery for a student on a specific skill
  Future<double> getSkillMastery({
    required String studentId,
    required String skillId,
  }) async {
    final db = await _dbHelper.database;
    final res = await db.query(
      'mastery',
      where: 'student_id = ? AND skill_id = ?',
      whereArgs: [studentId, skillId],
    );

    if (res.isNotEmpty) {
      return (res.first['mastery_probability'] as num).toDouble();
    }
    // Default initial mastery if not attempted yet
    return _bktEngine.parameters.initialMastery;
  }

  /// Pure adaptive difficulty selection policy:
  /// - New/unassessed student starts at 'easy'
  /// - Incorrect answer: never increases difficulty; steps down ('hard'->'medium', 'medium'->'easy', 'easy'->'easy')
  /// - Correct answer: gradual progression (<0.60 easy, <0.85 medium, >=0.85 with streak>=2 hard; never jumps easy->hard)
  static String selectTargetDifficulty({
    required double currentMastery,
    required bool? lastAnswerCorrect,
    required String? lastDifficulty,
    required int consecutiveCorrect,
  }) {
    if (lastAnswerCorrect == null) {
      return 'easy';
    }
    if (!lastAnswerCorrect) {
      if (lastDifficulty == 'hard') return 'medium';
      return 'easy';
    }

    String target;
    if (currentMastery < 0.60) {
      target = 'easy';
    } else if (currentMastery < 0.85 || consecutiveCorrect < 2) {
      target = 'medium';
    } else {
      target = 'hard';
    }

    // Prevent sudden easy -> hard jump
    if (lastDifficulty == 'easy' && target == 'hard') {
      return 'medium';
    }
    return target;
  }

  static List<String> fallbackOrderForPolicy({
    required String targetDifficulty,
    required bool? lastAnswerCorrect,
  }) {
    if (lastAnswerCorrect == false) {
      // Never escalate to 'hard' immediately after an incorrect answer
      if (targetDifficulty == 'medium') return const ['easy'];
      return const [];
    }
    switch (targetDifficulty) {
      case 'hard':
        return const ['medium', 'easy'];
      case 'medium':
        return const ['easy'];
      default:
        return const ['medium'];
    }
  }

  /// Select next adaptive question for a topic and student
  Future<Question?> getNextAdaptiveQuestion({
    required String studentId,
    required String topicId,
    required List<String> excludedQuestionIds,
  }) async {
    final db = await _dbHelper.database;

    // 1. Fetch skills for this topic
    final skillRows = await db.query(
      'skills',
      where: 'topic_id = ?',
      whereArgs: [topicId],
    );

    if (skillRows.isEmpty) return null;

    // 2. Determine target skill and current mastery
    String targetSkillId = skillRows.first['id'] as String;
    double currentMastery = 0.30;

    for (var sk in skillRows) {
      final sId = sk['id'] as String;
      final m = await getSkillMastery(studentId: studentId, skillId: sId);
      if (m < 0.85) {
        targetSkillId = sId;
        currentMastery = m;
        break;
      }
      currentMastery = m;
    }

    // 3. Inspect recent attempt history for this student & topic
    final recentAttempts = await db.query(
      'attempts',
      columns: ['is_correct', 'difficulty'],
      where: 'student_id = ? AND topic_id = ?',
      whereArgs: [studentId, topicId],
      orderBy: 'answered_at DESC',
      limit: 10,
    );

    bool? lastAnswerCorrect;
    String? lastDifficulty;
    int consecutiveCorrect = 0;
    if (recentAttempts.isNotEmpty) {
      lastAnswerCorrect = (recentAttempts.first['is_correct'] as int) == 1;
      lastDifficulty = recentAttempts.first['difficulty'] as String?;
      for (final row in recentAttempts) {
        if ((row['is_correct'] as int) == 1) {
          consecutiveCorrect++;
        } else {
          break;
        }
      }
    }

    // 4. Determine target difficulty using adaptive policy
    final targetDifficulty = selectTargetDifficulty(
      currentMastery: currentMastery,
      lastAnswerCorrect: lastAnswerCorrect,
      lastDifficulty: lastDifficulty,
      consecutiveCorrect: consecutiveCorrect,
    );

    // 5. Query questions matching target difficulty not yet answered in this session
    Question? selectedQuestion = await _queryQuestion(
      topicId: topicId,
      skillId: targetSkillId,
      difficulty: targetDifficulty,
      excludedIds: excludedQuestionIds,
    );

    // 6. Policy-safe exhaustion fallback (prefers easier/equal, never jumps to hard after wrong)
    if (selectedQuestion == null) {
      final fallbackDifficulties = fallbackOrderForPolicy(
        targetDifficulty: targetDifficulty,
        lastAnswerCorrect: lastAnswerCorrect,
      );

      for (var diff in fallbackDifficulties) {
        selectedQuestion = await _queryQuestion(
          topicId: topicId,
          skillId: targetSkillId,
          difficulty: diff,
          excludedIds: excludedQuestionIds,
        );
        if (selectedQuestion != null) break;
      }
    }

    // 7. If still exhausted for target skill, look across other skills in the same topic
    if (selectedQuestion == null) {
      selectedQuestion = await _queryQuestion(
        topicId: topicId,
        skillId: null,
        difficulty: lastAnswerCorrect == false ? 'easy' : null,
        excludedIds: excludedQuestionIds,
      );
    }

    return selectedQuestion;
  }

  Future<Question?> _queryQuestion({
    required String topicId,
    String? skillId,
    String? difficulty,
    required List<String> excludedIds,
  }) async {
    final db = await _dbHelper.database;

    final whereClauses = ['topic_id = ?'];
    final whereArgs = <dynamic>[topicId];

    if (skillId != null) {
      whereClauses.add('skill_id = ?');
      whereArgs.add(skillId);
    }
    if (difficulty != null) {
      whereClauses.add('difficulty = ?');
      whereArgs.add(difficulty);
    }
    if (excludedIds.isNotEmpty) {
      final placeholders = List.filled(excludedIds.length, '?').join(',');
      whereClauses.add('id NOT IN ($placeholders)');
      whereArgs.addAll(excludedIds);
    }

    final rows = await db.query(
      'questions',
      where: whereClauses.join(' AND '),
      whereArgs: whereArgs,
      orderBy: 'RANDOM()',
      limit: 1,
    );

    if (rows.isEmpty) return null;

    final qMap = rows.first;
    final qId = qMap['id'] as String;

    // Fetch options
    final optRows = await db.query(
      'question_options',
      where: 'question_id = ?',
      whereArgs: [qId],
      orderBy: 'order_index ASC',
    );

    final options = optRows.map((o) => QuestionOption.fromMap(o)).toList();
    return Question.fromMap(qMap, options);
  }

  /// Process answer submission, apply BKT calculation, and atomically record attempt and sync item
  Future<BktCalculationResult> submitAnswer({
    required String studentId,
    required Question question,
    required String selectedOptionId,
  }) async {
    final db = await _dbHelper.database;

    // Validate correctness
    final isCorrect = question.options.any(
      (opt) => opt.id == selectedOptionId && opt.isCorrect,
    );

    // 1. Get prior mastery
    final priorMastery = await getSkillMastery(
      studentId: studentId,
      skillId: question.skillId,
    );

    // 2. Calculate BKT update
    final bktResult = _bktEngine.updateMastery(
      currentMastery: priorMastery,
      isCorrect: isCorrect,
    );

    final now = DateTime.now();
    final attemptId = _uuid.v4();

    // Determine authoritative primary_class_id and content_class_id from SQLite
    String? primaryClassId;
    final stuRows = await db.query('students', columns: ['class_id'], where: 'id = ?', whereArgs: [studentId]);
    if (stuRows.isNotEmpty) {
      primaryClassId = stuRows.first['class_id'] as String?;
    }

    String? contentClassId;
    final topicClassRows = await db.rawQuery('''
      SELECT s.class_id
      FROM topics t
      JOIN subjects s ON t.subject_id = s.id
      WHERE t.id = ?
      LIMIT 1
    ''', [question.topicId]);
    if (topicClassRows.isNotEmpty) {
      contentClassId = topicClassRows.first['class_id'] as String?;
    }

    final bool isAcademicAttempt = primaryClassId != null &&
        contentClassId != null &&
        contentClassId == primaryClassId;

    // 3. Atomic transaction: Save attempt, update mastery, append history, queue sync item ONLY if academic
    await db.transaction((txn) async {
      // a) Insert attempt record (saved locally for both academic & exploration)
      final attempt = Attempt(
        id: attemptId,
        studentId: studentId,
        questionId: question.id,
        topicId: question.topicId,
        skillId: question.skillId,
        selectedOptionId: selectedOptionId,
        isCorrect: isCorrect,
        difficulty: question.difficulty,
        masteryBefore: priorMastery,
        masteryAfter: bktResult.updatedMastery,
        answeredAt: now,
        createdAt: now,
        contentClassId: contentClassId,
      );
      await txn.insert('attempts', attempt.toMap());

      // b) Upsert mastery table (skills are namespaced by class so exploration never mixes)
      final existingMastery = await txn.query(
        'mastery',
        where: 'student_id = ? AND skill_id = ?',
        whereArgs: [studentId, question.skillId],
      );

      int attemptsCount = 1;
      int correctCount = isCorrect ? 1 : 0;
      if (existingMastery.isNotEmpty) {
        attemptsCount = (existingMastery.first['attempts_count'] as int) + 1;
        correctCount = (existingMastery.first['correct_count'] as int) + (isCorrect ? 1 : 0);
      }

      await txn.insert(
        'mastery',
        {
          'id': '${studentId}_${question.skillId}',
          'student_id': studentId,
          'skill_id': question.skillId,
          'mastery_probability': bktResult.updatedMastery,
          'attempts_count': attemptsCount,
          'correct_count': correctCount,
          'last_updated_at': now.toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      // c) Append mastery history
      await txn.insert('mastery_history', {
        'id': _uuid.v4(),
        'student_id': studentId,
        'skill_id': question.skillId,
        'attempt_id': attemptId,
        'mastery_probability': bktResult.updatedMastery,
        'timestamp': now.toIso8601String(),
      });

      // d) Add to persistent academic sync queue ONLY when content_class_id == primary_class_id
      if (isAcademicAttempt) {
        final syncPayload = {
          'attempt_id': attemptId,
          'student_id': studentId,
          'question_id': question.id,
          'topic_id': question.topicId,
          'skill_id': question.skillId,
          'selected_option_id': selectedOptionId,
          'is_correct': isCorrect,
          'difficulty': question.difficulty,
          'mastery_before': priorMastery,
          'mastery_after': bktResult.updatedMastery,
          'content_class_id': contentClassId,
          'answered_at': now.toIso8601String(),
          'created_at': now.toIso8601String(),
        };

        await txn.insert('sync_queue', {
          'id': _uuid.v4(),
          'entity_type': 'attempt',
          'entity_id': attemptId,
          'payload_json': json.encode(syncPayload),
          'created_at': now.toIso8601String(),
          'retry_count': 0,
          'status': 'pending',
        });
      }
    });

    return bktResult;
  }
}
