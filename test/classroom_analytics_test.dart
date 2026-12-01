import 'package:flutter_test/flutter_test.dart';
import 'package:shiksha_edge/core/analytics/classroom_analytics.dart';
import 'package:shiksha_edge/models/classroom.dart';
import 'package:shiksha_edge/models/student_profile.dart';
import 'package:shiksha_edge/models/student_progress.dart';

void main() {
  group('Classroom & Student Analytics (Real Supabase Schema Mapping)', () {
    final now = DateTime.now().toUtc();
    final classroom = Classroom(
      id: '76c1e0de-03b6-4d34-8170-4af95db8fcba',
      teacherId: 'teacher-1',
      name: 'math_5',
      grade: 5,
      academicYear: '2026-27',
      classroomCode: 'SE-G5-XQ79',
      createdAt: now,
      updatedAt: now,
    );

    final gangadhar = StudentProfile.fromJson({
      'id': '8efc8b3a-95f2-4632-ab6b-19c5c241e9d4',
      'name': 'Gangadhar',
      'full_name': null,
      'username': 'gangadharkp',
      'class_id': 'class_5',
      'grade': null,
      'created_at': now.toIso8601String(),
      'updated_at': now.toIso8601String(),
    });

    final zeroAttemptStudent = StudentProfile.fromJson({
      'id': 'student-zero',
      'name': 'Meera',
      'class_id': 'class_5',
    });

    List<StudentAttemptRecord> build13Attempts() {
      return [
        for (var i = 0; i < 13; i++)
          StudentAttemptRecord.fromJson({
            'id': 'att-$i',
            'student_id': gangadhar.id,
            'question_id': 'c05_math_q$i',
            'topic_id': i < 7 ? 'Fractions' : 'Decimals',
            'skill_id': i < 7 ? 'skill_fractions' : 'skill_decimals',
            'selected_option_id': 'opt-1',
            'is_correct': i < 9, // 9 correct, 4 incorrect => 69.23%
            'difficulty': i % 3 == 0 ? 'easy' : (i % 3 == 1 ? 'medium' : 'hard'),
            'mastery_before': 0.30 + (i * 0.03),
            'mastery_after': 0.35 + (i * 0.03),
            'content_class_id': 'class_5',
            'classroom_id': null, // Student app leaves classroom_id NULL
            'answered_at': now.add(Duration(minutes: i)).toIso8601String(),
            'created_at': now.add(Duration(minutes: i)).toIso8601String(),
            'synced_at': now.add(const Duration(minutes: 20)).toIso8601String(),
          }),
      ];
    }

    test('maps legacy student fields (name + class_id) without NULL', () {
      expect(gangadhar.fullName, 'Gangadhar');
      expect(gangadhar.username, 'gangadharkp');
      expect(gangadhar.grade, 5);
    });

    test('computes 13 attempts (9 correct, 4 incorrect, 69.23%) with classroom_id=NULL',
        () {
      final attempts = [
        ...build13Attempts(),
        // Legacy demo & wrong-grade attempts that MUST be excluded
        StudentAttemptRecord.fromJson({
          'id': 'demo-1',
          'student_id': gangadhar.id,
          'question_id': 'demo_q1',
          'is_correct': true,
          'content_class_id': 'class_5',
          'created_at': now.toIso8601String(),
        }),
        StudentAttemptRecord.fromJson({
          'id': 'wrong-grade-1',
          'student_id': gangadhar.id,
          'question_id': 'c06_math_q1',
          'is_correct': true,
          'content_class_id': 'class_6',
          'created_at': now.toIso8601String(),
        }),
      ];

      final classSummary = ClassroomAnalyticsCalculator.computeClassroomAnalytics(
        classroom: classroom,
        approvedStudents: [gangadhar, zeroAttemptStudent],
        allAttempts: attempts,
      );

      expect(classSummary.totalAttempts, 13);
      expect(classSummary.correctAnswers, 9);
      expect(classSummary.incorrectAnswers, 4);
      expect(classSummary.accuracyPercent, closeTo(69.23, 0.01));
      expect(classSummary.studentRows.length, 2);
      expect(classSummary.studentRows.last.hasActivity, isFalse);

      final stuSummary = ClassroomAnalyticsCalculator.computeStudentAnalytics(
        student: gangadhar,
        studentAttempts: attempts,
        classroomClassId: 'class_5',
      );
      expect(stuSummary.totalAttempts, 13);
      expect(stuSummary.latestSkillMasteries.length, 2);
      expect(stuSummary.bktProgression.length, 13);

      // Adding a 14th attempt recalculates accuracy dynamically
      final updatedAttempts = [
        ...attempts,
        StudentAttemptRecord.fromJson({
          'id': 'att-13',
          'student_id': gangadhar.id,
          'question_id': 'c05_math_q13',
          'topic_id': 'Decimals',
          'skill_id': 'skill_decimals',
          'is_correct': true,
          'mastery_before': 0.71,
          'mastery_after': 0.78,
          'content_class_id': 'class_5',
          'classroom_id': null,
          'answered_at': now.add(const Duration(minutes: 25)).toIso8601String(),
          'created_at': now.add(const Duration(minutes: 25)).toIso8601String(),
        }),
      ];
      final updatedSummary =
          ClassroomAnalyticsCalculator.computeClassroomAnalytics(
        classroom: classroom,
        approvedStudents: [gangadhar, zeroAttemptStudent],
        allAttempts: updatedAttempts,
      );
      expect(updatedSummary.totalAttempts, 14);
      expect(updatedSummary.correctAnswers, 10);
      expect(updatedSummary.accuracyPercent, closeTo(71.43, 0.01));
    });
  });
}
