import 'package:flutter_test/flutter_test.dart';
import 'package:shikshaedge/models/models.dart';
import 'package:shikshaedge/services/classroom/classroom_service.dart';
import 'package:shikshaedge/services/connectivity/connectivity_service.dart';
import 'package:shikshaedge/services/synchronization/sync_service.dart';
import 'package:shikshaedge/repositories/student_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('ShikshaEdge 2.1 Models & Localization', () {
    test('Student preserves classroom metadata through toMap and fromMap', () {
      final now = DateTime.parse('2026-12-01T10:00:00.000Z');
      final s = Student(
        id: 'stu-1',
        name: 'Aarav',
        classId: 'class_4',
        preferredLanguage: 'hi',
        avatarId: 'avatar_owl',
        classroomCode: 'CLS04A',
        classroomId: 'room-uuid-4',
        classroomName: 'Class 4 Rose',
        classroomSection: 'A',
        createdAt: now,
        lastActiveAt: now,
      );

      final roundTrip = Student.fromMap(s.toMap());
      expect(roundTrip.classroomCode, 'CLS04A');
      expect(roundTrip.classroomId, 'room-uuid-4');
      expect(roundTrip.classroomName, 'Class 4 Rose');
      expect(roundTrip.classroomSection, 'A');
      expect(roundTrip.preferredLanguage, 'hi');
    });

    test('Question and QuestionOption localize en/kn/hi and fallback gracefully', () {
      final qWithHi = Question(
        id: 'c03_math_ch01_q_easy_1',
        topicId: 'c03_math_ch01',
        skillId: 'c03_math_ch01_skill',
        difficulty: 'easy',
        questionText: 'How many sides does a triangle have?',
        questionTextKn: 'ತ್ರಿಭುಜಕ್ಕೆ ಎಷ್ಟು ಬದಿಗಳಿವೆ?',
        questionTextHi: 'त्रिभुज की कितनी भुजाएँ होती हैं?',
        explanation: 'A triangle has 3 sides.',
        explanationKn: 'ತ್ರಿಭುಜಕ್ಕೆ 3 ಬದಿಗಳಿವೆ.',
        explanationHi: 'त्रिभुज की 3 भुजाएँ होती हैं।',
        hint: 'Count the lines.',
        hintKn: 'ರೇಖೆಗಳನ್ನು ಎಣಿಸಿ.',
        hintHi: 'रेखाएँ गिनें।',
        options: [
          QuestionOption(id: 'o1', questionId: 'c03_math_ch01_q_easy_1', optionText: '3', optionTextKn: '3', optionTextHi: '3', isCorrect: true, orderIndex: 1),
          QuestionOption(id: 'o2', questionId: 'c03_math_ch01_q_easy_1', optionText: '4', optionTextKn: '4', optionTextHi: '4', isCorrect: false, orderIndex: 2),
        ],
      );

      expect(qWithHi.hasTranslation('en'), isTrue);
      expect(qWithHi.hasTranslation('kn'), isTrue);
      expect(qWithHi.hasTranslation('hi'), isTrue);
      expect(qWithHi.localizedQuestion('hi'), 'त्रिभुज की कितनी भुजाएँ होती हैं?');
      expect(qWithHi.localizedHint('hi'), 'रेखाएँ गिनें।');
      expect(qWithHi.localizedExplanation('hi'), 'त्रिभुज की 3 भुजाएँ होती हैं।');

      final qWithoutHi = Question(
        id: 'legacy_q1',
        topicId: 't1',
        skillId: 's1',
        difficulty: 'easy',
        questionText: 'English question',
        questionTextKn: 'Kannada question',
        explanation: 'English exp',
        explanationKn: 'Kannada exp',
        hint: 'English hint',
        hintKn: 'Kannada hint',
        options: [
          QuestionOption(id: 'o1', questionId: 'legacy_q1', optionText: 'Opt A', optionTextKn: 'Opt A Kn', isCorrect: true, orderIndex: 1),
        ],
      );

      expect(qWithoutHi.hasTranslation('hi'), isFalse);
      expect(qWithoutHi.localizedQuestion('hi'), 'English question');
      expect(qWithoutHi.options.first.localizedText('hi'), 'Opt A');
    });
  });

  group('ShikshaEdge 2.1 Classroom & SyncMetrics', () {
    test('ClassroomService.normalizeCode trims, uppercases, and strips spaces', () {
      final service = ClassroomService(
        studentRepo: StudentRepository(),
        connectivity: ConnectivityService(),
        syncService: SyncService(),
      );
      expect(service.normalizeCode('  cls 06 a '), 'CLS06A');
      expect(service.normalizeCode('ab12'), 'AB12');
      expect(service.normalizeCode('  class-3-edu '), 'CLASS-3-EDU');
      expect(service.normalizeCode('Class-4-EDU'), 'CLASS-4-EDU');
      expect(service.normalizeCode(' CLASS-5-EDU  '), 'CLASS-5-EDU');
      expect(service.normalizeCode('class-6-edu'), 'CLASS-6-EDU');
      expect(service.normalizeCode(' Class-7-Edu '), 'CLASS-7-EDU');
    });

    test('SyncMetrics and SyncResult track payload bytes, transfer rate, and enrollment status', () {
      const metrics = SyncMetrics(
        recordsAttempted: 4,
        recordsSynced: 3,
        recordsFailed: 1,
        jsonPayloadBytes: 2048,
        syncDurationMs: 500,
        payloadTransferRateKbps: 4.0,
      );
      final result = SyncResult(
        status: SyncStatus.partial,
        pendingCount: 1,
        syncedCount: 3,
        localOnlyCount: 2,
        message: 'Partial sync',
        metrics: metrics,
      );

      expect(result.status, SyncStatus.partial);
      expect(result.localOnlyCount, 2);
      expect(result.metrics?.jsonPayloadBytes, 2048);
      expect(result.metrics?.payloadTransferRateKbps, 4.0);
    });
  });
}
