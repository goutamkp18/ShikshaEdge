import 'package:shiksha_edge/models/classroom.dart';
import 'package:shiksha_edge/models/student_profile.dart';
import 'package:shiksha_edge/models/student_progress.dart';

class BreakdownStat {
  const BreakdownStat({
    required this.label,
    required this.attempts,
    required this.correct,
  });

  final String label;
  final int attempts;
  final int correct;

  int get incorrect => attempts - correct;
  double get accuracyPercent =>
      attempts == 0 ? 0.0 : (correct * 100.0) / attempts;
}

class SkillMasterySummary {
  const SkillMasterySummary({
    required this.skillId,
    required this.label,
    required this.latestMastery,
    required this.attempts,
    required this.lastAttemptAt,
  });

  final String skillId;
  final String label;
  final double latestMastery; // 0.0 - 1.0
  final int attempts;
  final DateTime lastAttemptAt;

  int get masteryPercent => (latestMastery * 100).round().clamp(0, 100);
}

class StudentPerformanceRow {
  const StudentPerformanceRow({
    required this.student,
    required this.attempts,
    required this.correct,
    required this.incorrect,
    required this.accuracyPercent,
    required this.latestMastery,
    required this.lastActivityAt,
  });

  final StudentProfile student;
  final int attempts;
  final int correct;
  final int incorrect;
  final double? accuracyPercent; // null when attempts == 0
  final double? latestMastery;
  final DateTime? lastActivityAt;

  bool get hasActivity => attempts > 0;
  bool get needsAttention =>
      hasActivity &&
      ((accuracyPercent ?? 100) < 50.0 ||
          (latestMastery != null && latestMastery! < 0.50));
}

class TeacherAnalyticsSummary {
  const TeacherAnalyticsSummary({
    required this.totalClassrooms,
    required this.totalApprovedStudents,
    required this.pendingJoinRequests,
    required this.totalAttempts,
    required this.correctAnswers,
    required this.incorrectAnswers,
    required this.overallAccuracyPercent,
    required this.participatingStudents,
    required this.averageStudentAccuracyPercent,
    required this.lastSyncActivity,
    required this.studentsNeedingAttention,
    required this.recentAttempts,
  });

  final int totalClassrooms;
  final int totalApprovedStudents;
  final int pendingJoinRequests;
  final int totalAttempts;
  final int correctAnswers;
  final int incorrectAnswers;
  final double overallAccuracyPercent;
  final int participatingStudents;
  final double averageStudentAccuracyPercent;
  final DateTime? lastSyncActivity;
  final List<StudentPerformanceRow> studentsNeedingAttention;
  final List<StudentAttemptRecord> recentAttempts;
}

class ClassroomAnalyticsSummary {
  const ClassroomAnalyticsSummary({
    required this.classroom,
    required this.approvedStudents,
    required this.totalAttempts,
    required this.correctAnswers,
    required this.incorrectAnswers,
    required this.accuracyPercent,
    required this.subjectBreakdown,
    required this.topicBreakdown,
    required this.studentRows,
    required this.recentActivity,
  });

  final Classroom classroom;
  final List<StudentProfile> approvedStudents;
  final int totalAttempts;
  final int correctAnswers;
  final int incorrectAnswers;
  final double accuracyPercent;
  final List<BreakdownStat> subjectBreakdown;
  final List<BreakdownStat> topicBreakdown;
  final List<StudentPerformanceRow> studentRows;
  final List<StudentAttemptRecord> recentActivity;
}

class StudentAnalyticsSummary {
  const StudentAnalyticsSummary({
    required this.student,
    required this.totalAttempts,
    required this.correctAnswers,
    required this.incorrectAnswers,
    required this.accuracyPercent,
    required this.difficultyBreakdown,
    required this.subjectBreakdown,
    required this.topicBreakdown,
    required this.bktProgression,
    required this.latestSkillMasteries,
    required this.recentAttempts,
    required this.lastSyncAt,
    required this.weakTopics,
    required this.strongTopics,
  });

  final StudentProfile student;
  final int totalAttempts;
  final int correctAnswers;
  final int incorrectAnswers;
  final double accuracyPercent;
  final Map<String, BreakdownStat> difficultyBreakdown;
  final List<BreakdownStat> subjectBreakdown;
  final List<BreakdownStat> topicBreakdown;
  final List<StudentAttemptRecord> bktProgression; // chronological with masteryBefore/After
  final List<SkillMasterySummary> latestSkillMasteries;
  final List<StudentAttemptRecord> recentAttempts;
  final DateTime? lastSyncAt;
  final List<BreakdownStat> weakTopics;
  final List<BreakdownStat> strongTopics;
}

class ClassroomAnalyticsCalculator {
  const ClassroomAnalyticsCalculator._();

  static bool isValidAcademicAttempt(StudentAttemptRecord attempt) {
    final q = (attempt.questionId ?? '').trim().toLowerCase();
    final t = (attempt.topicId ?? attempt.topic ?? '').trim().toLowerCase();
    if (q.startsWith('demo_') ||
        q.startsWith('test_') ||
        t == 'demo' ||
        t == 'test') {
      return false;
    }
    return true;
  }

  static List<StudentAttemptRecord> filterAttemptsForClassroom({
    required Classroom classroom,
    required Set<String> activeStudentIds,
    required List<StudentAttemptRecord> allAttempts,
  }) {
    final seenIds = <String>{};
    final result = <StudentAttemptRecord>[];
    for (final a in allAttempts) {
      if (!seenIds.add(a.id)) continue;
      if (!isValidAcademicAttempt(a)) continue;
      if (!activeStudentIds.contains(a.studentId)) continue;

      if (a.classroomId != null && a.classroomId!.isNotEmpty) {
        if (a.classroomId != classroom.id) continue;
      } else {
        final cc = a.contentClassId?.trim() ?? '';
        if (cc.isNotEmpty && cc != classroom.classId) continue;
      }
      result.add(a);
    }
    result.sort(
      (a, b) => a.effectiveAttemptedAt.compareTo(b.effectiveAttemptedAt),
    );
    return result;
  }

  static TeacherAnalyticsSummary computeTeacherOverview({
    required List<Classroom> classrooms,
    required Map<String, List<StudentProfile>> approvedStudentsByClassroom,
    required List<StudentAttemptRecord> allAttempts,
    required int pendingJoinRequests,
  }) {
    final uniqueStudents = <String, StudentProfile>{};
    final authorizedAttemptsMap = <String, StudentAttemptRecord>{};

    for (final c in classrooms) {
      final students = approvedStudentsByClassroom[c.id] ?? const [];
      final studentIds = students.map((s) => s.id).toSet();
      for (final s in students) {
        uniqueStudents[s.id] = s;
      }
      final classAttempts = filterAttemptsForClassroom(
        classroom: c,
        activeStudentIds: studentIds,
        allAttempts: allAttempts,
      );
      for (final a in classAttempts) {
        authorizedAttemptsMap[a.id] = a;
      }
    }

    final attempts = authorizedAttemptsMap.values.toList()
      ..sort((a, b) => b.effectiveAttemptedAt.compareTo(a.effectiveAttemptedAt));

    final totalAttempts = attempts.length;
    final correctAnswers = attempts.where((a) => a.isCorrect == true).length;
    final incorrectAnswers = totalAttempts - correctAnswers;
    final overallAccuracy =
        totalAttempts == 0 ? 0.0 : (correctAnswers * 100.0) / totalAttempts;

    final rows = _buildStudentRows(
      uniqueStudents.values.toList(),
      attempts,
    );
    final participating = rows.where((r) => r.hasActivity).toList();
    final avgStudentAcc = participating.isEmpty
        ? 0.0
        : participating
                .map((r) => r.accuracyPercent ?? 0.0)
                .reduce((a, b) => a + b) /
            participating.length;

    DateTime? lastSync;
    for (final a in attempts) {
      final ts = a.syncedAt ?? a.effectiveAttemptedAt;
      if (lastSync == null || ts.isAfter(lastSync)) {
        lastSync = ts;
      }
    }

    final attention = rows.where((r) => r.needsAttention).toList();

    return TeacherAnalyticsSummary(
      totalClassrooms: classrooms.length,
      totalApprovedStudents: uniqueStudents.length,
      pendingJoinRequests: pendingJoinRequests,
      totalAttempts: totalAttempts,
      correctAnswers: correctAnswers,
      incorrectAnswers: incorrectAnswers,
      overallAccuracyPercent: overallAccuracy,
      participatingStudents: participating.length,
      averageStudentAccuracyPercent: avgStudentAcc,
      lastSyncActivity: lastSync,
      studentsNeedingAttention: attention,
      recentAttempts: attempts.take(10).toList(),
    );
  }

  static ClassroomAnalyticsSummary computeClassroomAnalytics({
    required Classroom classroom,
    required List<StudentProfile> approvedStudents,
    required List<StudentAttemptRecord> allAttempts,
  }) {
    final activeIds = approvedStudents.map((s) => s.id).toSet();
    final attempts = filterAttemptsForClassroom(
      classroom: classroom,
      activeStudentIds: activeIds,
      allAttempts: allAttempts,
    );

    final totalAttempts = attempts.length;
    final correctAnswers = attempts.where((a) => a.isCorrect == true).length;
    final incorrectAnswers = totalAttempts - correctAnswers;
    final accuracy =
        totalAttempts == 0 ? 0.0 : (correctAnswers * 100.0) / totalAttempts;

    final subjectBreakdown = _groupBreakdown(
      attempts,
      (a) => a.resolvedSubject,
    );
    final topicBreakdown = _groupBreakdown(
      attempts,
      (a) => a.resolvedTopic,
    );
    final studentRows = _buildStudentRows(approvedStudents, attempts);
    final recent = [...attempts]
      ..sort((a, b) => b.effectiveAttemptedAt.compareTo(a.effectiveAttemptedAt));

    return ClassroomAnalyticsSummary(
      classroom: classroom,
      approvedStudents: approvedStudents,
      totalAttempts: totalAttempts,
      correctAnswers: correctAnswers,
      incorrectAnswers: incorrectAnswers,
      accuracyPercent: accuracy,
      subjectBreakdown: subjectBreakdown,
      topicBreakdown: topicBreakdown,
      studentRows: studentRows,
      recentActivity: recent.take(15).toList(),
    );
  }

  static StudentAnalyticsSummary computeStudentAnalytics({
    required StudentProfile student,
    required List<StudentAttemptRecord> studentAttempts,
    String? classroomClassId,
  }) {
    final seen = <String>{};
    final filtered = <StudentAttemptRecord>[];
    for (final a in studentAttempts) {
      if (a.studentId != student.id) continue;
      if (!seen.add(a.id)) continue;
      if (!isValidAcademicAttempt(a)) continue;
      if (classroomClassId != null &&
          classroomClassId.isNotEmpty &&
          a.classroomId == null) {
        final cc = a.contentClassId?.trim() ?? '';
        if (cc.isNotEmpty && cc != classroomClassId) continue;
      }
      filtered.add(a);
    }
    filtered.sort(
      (a, b) => a.effectiveAttemptedAt.compareTo(b.effectiveAttemptedAt),
    );

    final total = filtered.length;
    final correct = filtered.where((a) => a.isCorrect == true).length;
    final incorrect = total - correct;
    final accuracy = total == 0 ? 0.0 : (correct * 100.0) / total;

    final difficultyMap = <String, BreakdownStat>{
      'easy': _statFor(
        'Easy',
        filtered.where((a) => a.resolvedDifficulty == 'easy').toList(),
      ),
      'medium': _statFor(
        'Medium',
        filtered.where((a) => a.resolvedDifficulty == 'medium').toList(),
      ),
      'hard': _statFor(
        'Hard',
        filtered.where((a) => a.resolvedDifficulty == 'hard').toList(),
      ),
    };

    final subjectBreakdown =
        _groupBreakdown(filtered, (a) => a.resolvedSubject);
    final topicBreakdown = _groupBreakdown(filtered, (a) => a.resolvedTopic);

    final bktProgression = filtered
        .where((a) => a.masteryBefore != null || a.masteryAfter != null)
        .toList();

    final skillGroups = <String, List<StudentAttemptRecord>>{};
    for (final a in filtered) {
      if (a.masteryAfter == null) continue;
      skillGroups.putIfAbsent(a.resolvedSkill, () => []).add(a);
    }
    final latestSkillMasteries = skillGroups.entries.map((e) {
      final list = e.value;
      final last = list.last;
      return SkillMasterySummary(
        skillId: e.key,
        label: last.resolvedTopic,
        latestMastery: last.masteryAfter!.clamp(0.0, 1.0),
        attempts: list.length,
        lastAttemptAt: last.effectiveAttemptedAt,
      );
    }).toList()
      ..sort((a, b) => a.latestMastery.compareTo(b.latestMastery));

    DateTime? lastSync = student.lastActiveAt;
    for (final a in filtered) {
      final ts = a.syncedAt ?? a.effectiveAttemptedAt;
      if (lastSync == null || ts.isAfter(lastSync)) {
        lastSync = ts;
      }
    }

    final weakTopics = topicBreakdown
        .where((t) => t.attempts > 0 && t.accuracyPercent < 60.0)
        .toList();
    final strongTopics = topicBreakdown
        .where((t) => t.attempts > 0 && t.accuracyPercent >= 80.0)
        .toList();

    final recent = [...filtered]
      ..sort((a, b) => b.effectiveAttemptedAt.compareTo(a.effectiveAttemptedAt));

    return StudentAnalyticsSummary(
      student: student,
      totalAttempts: total,
      correctAnswers: correct,
      incorrectAnswers: incorrect,
      accuracyPercent: accuracy,
      difficultyBreakdown: difficultyMap,
      subjectBreakdown: subjectBreakdown,
      topicBreakdown: topicBreakdown,
      bktProgression: bktProgression,
      latestSkillMasteries: latestSkillMasteries,
      recentAttempts: recent.take(20).toList(),
      lastSyncAt: lastSync,
      weakTopics: weakTopics,
      strongTopics: strongTopics,
    );
  }

  static List<StudentPerformanceRow> _buildStudentRows(
    List<StudentProfile> students,
    List<StudentAttemptRecord> attempts,
  ) {
    final byStudent = <String, List<StudentAttemptRecord>>{};
    for (final a in attempts) {
      byStudent.putIfAbsent(a.studentId, () => []).add(a);
    }

    final rows = students.map((s) {
      final list = byStudent[s.id] ?? const <StudentAttemptRecord>[];
      final count = list.length;
      final correct = list.where((a) => a.isCorrect == true).length;
      final incorrect = count - correct;
      final acc = count == 0 ? null : (correct * 100.0) / count;
      double? latestMastery = s.overallMastery;
      DateTime? lastAt;
      if (list.isNotEmpty) {
        final sorted = [...list]
          ..sort((a, b) => a.effectiveAttemptedAt.compareTo(b.effectiveAttemptedAt));
        lastAt = sorted.last.effectiveAttemptedAt;
        final withMastery = sorted.where((a) => a.masteryAfter != null).toList();
        if (withMastery.isNotEmpty) {
          latestMastery = withMastery.last.masteryAfter;
        }
      }
      return StudentPerformanceRow(
        student: s,
        attempts: count,
        correct: correct,
        incorrect: incorrect,
        accuracyPercent: acc,
        latestMastery: latestMastery,
        lastActivityAt: lastAt,
      );
    }).toList();

    rows.sort((a, b) {
      if (a.hasActivity != b.hasActivity) return a.hasActivity ? -1 : 1;
      return a.student.fullName
          .toLowerCase()
          .compareTo(b.student.fullName.toLowerCase());
    });
    return rows;
  }

  static List<BreakdownStat> _groupBreakdown(
    List<StudentAttemptRecord> attempts,
    String Function(StudentAttemptRecord) keySelector,
  ) {
    final grouped = <String, List<StudentAttemptRecord>>{};
    for (final a in attempts) {
      grouped.putIfAbsent(keySelector(a), () => []).add(a);
    }
    final stats = grouped.entries
        .map((e) => _statFor(e.key, e.value))
        .toList()
      ..sort((a, b) => b.attempts.compareTo(a.attempts));
    return stats;
  }

  static BreakdownStat _statFor(
    String label,
    List<StudentAttemptRecord> list,
  ) {
    final correct = list.where((a) => a.isCorrect == true).length;
    return BreakdownStat(
      label: label,
      attempts: list.length,
      correct: correct,
    );
  }
}
