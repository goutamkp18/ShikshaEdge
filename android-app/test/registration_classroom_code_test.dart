import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shikshaedge/core/localization/app_localizations.dart';
import 'package:shikshaedge/core/theme/app_theme.dart';
import 'package:shikshaedge/features/content_packs/content_packs_screen.dart';
import 'package:shikshaedge/features/dashboard/home_dashboard_screen.dart';
import 'package:shikshaedge/features/student_profile/registration_screen.dart';
import 'package:shikshaedge/models/models.dart';
import 'package:shikshaedge/repositories/content_repository.dart';
import 'package:shikshaedge/repositories/progress_repository.dart';
import 'package:shikshaedge/repositories/student_repository.dart';
import 'package:shikshaedge/services/classroom/classroom_service.dart';
import 'package:shikshaedge/services/connectivity/connectivity_service.dart';
import 'package:shikshaedge/services/synchronization/sync_service.dart';
import 'package:shikshaedge/shared/providers/app_providers.dart';

class _FakeConnectivityService extends ConnectivityService {
  @override
  Stream<bool> get isOnlineStream => const Stream.empty();

  @override
  Future<bool> checkIsOnline() async => true;

  @override
  Future<NetworkReachability> checkReachability() async => NetworkReachability.online;
}

class _FakeClassroomService extends ClassroomService {
  StudentEnrollmentState nextState;

  _FakeClassroomService(this.nextState)
      : super(
          studentRepo: StudentRepository(),
          connectivity: _FakeConnectivityService(),
          syncService: SyncService(autoSync: false),
        );

  @override
  Future<StudentEnrollmentState> refreshEnrollmentState(Student student) async =>
      nextState;
}

class _FakeContentRepository extends ContentRepository {
  final List<Subject> subjects;
  _FakeContentRepository(this.subjects);

  @override
  Future<List<Subject>> getSubjectsForClass(String classId) async => subjects;
}

class _FakeProgressRepository extends ProgressRepository {
  @override
  Future<StudentAnalytics> getAnalyticsForStudent(String studentId) async {
    return StudentAnalytics(
      overallMastery: 0.0,
      hasAssessmentEvidence: false,
      totalAttempts: 0,
      correctAttempts: 0,
      accuracyPercentage: 0.0,
      streakDays: 0,
      completedLessonsCount: 0,
      topicSummaries: const [],
      recentAttempts: const [],
      masteryHistorySpots: const [],
    );
  }

  @override
  Future<Map<String, dynamic>?> getLastStartedLesson(String studentId) async => null;
}

class _FakeSyncService extends SyncService {
  _FakeSyncService() : super(autoSync: false);

  @override
  Future<SyncResult> getSyncState() async {
    return SyncResult(
      status: SyncStatus.offline,
      pendingCount: 0,
      message: 'Offline',
    );
  }
}

class _FixedStudentNotifier extends ActiveStudentNotifier {
  final Student? fixed;
  _FixedStudentNotifier(this.fixed) : super(StudentRepository()) {
    state = AsyncValue.data(fixed);
  }

  @override
  Future<void> loadActiveStudent() async {
    state = AsyncValue.data(fixed);
  }

  Future<void> refresh() async {
    state = AsyncValue.data(fixed);
  }
}

Widget _wrap(Widget child, {List<Override> overrides = const []}) {
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en'), Locale('kn'), Locale('hi')],
      home: child,
    ),
  );
}

Student _makeStudent({String? classroomId, String? classroomCode, String? classroomName}) {
  final now = DateTime.now();
  return Student(
    id: 'stu-1',
    name: 'Ananya Rao',
    classId: 'class_5',
    preferredLanguage: 'en',
    avatarId: 'avatar_owl',
    phoneNumber: '+919876543210',
    schoolName: 'Govt Higher Primary School',
    schoolAddress: 'MG Road',
    district: 'Mysuru',
    state: 'Karnataka',
    classroomId: classroomId,
    classroomCode: classroomCode,
    classroomName: classroomName,
    createdAt: now,
    lastActiveAt: now,
  );
}

void main() {
  test('Username and Indian contact phone validation rules work as expected', () {
    expect(ClassroomService.isValidUsername('ananya_5a'), isTrue);
    expect(ClassroomService.isValidUsername('ab'), isFalse);
    expect(ClassroomService.isValidUsername('bad user!'), isFalse);
    expect(ClassroomService.normalizeIndianPhone('9876543210'), equals('+919876543210'));
    expect(ClassroomService.normalizeIndianPhone('+91 98765-43210'), equals('+919876543210'));
    expect(ClassroomService.normalizeIndianPhone('09876543210'), equals('+919876543210'));
    expect(ClassroomService.normalizeIndianPhone('12345'), isNull);
    expect(ClassroomService.normalizeIndianPhone('5123456789'), isNull);
  });

  testWidgets('Student Registration has username, contact phone, no classroom code, and Grades 3-7 only',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_wrap(const RegistrationScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Student Registration'), findsOneWidget);
    expect(find.text('Personal & Account Information'), findsOneWidget);
    expect(find.text('Unique Username *'), findsOneWidget);
    expect(find.text('Phone Number (Contact Info) *'), findsOneWidget);
    expect(find.text('School Information'), findsOneWidget);
    expect(find.text('Classroom Code *'), findsNothing);
    expect(find.text('Grade 3'), findsOneWidget);
    expect(find.text('Grade 7'), findsOneWidget);
    expect(find.text('Grade 8'), findsNothing);

    final submitBtn = tester.widget<ElevatedButton>(find.byType(ElevatedButton).last);
    expect(submitBtn.onPressed, isNull);
  });

  testWidgets('Unapproved student dashboard shows Join Your Classroom and hides fake Continue Learning',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final student = _makeStudent();
    await tester.pumpWidget(
      _wrap(
        const HomeDashboardScreen(),
        overrides: [
          activeStudentProvider.overrideWith((_) => _FixedStudentNotifier(student)),
          classroomServiceProvider.overrideWithValue(
            _FakeClassroomService(
              const StudentEnrollmentState(status: ClassroomEnrollmentStatus.notJoined),
            ),
          ),
          connectivityServiceProvider.overrideWithValue(_FakeConnectivityService()),
          contentRepositoryProvider.overrideWithValue(_FakeContentRepository(const [])),
          progressRepositoryProvider.overrideWithValue(_FakeProgressRepository()),
          syncServiceProvider.overrideWithValue(_FakeSyncService()),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Join Your Classroom'), findsOneWidget);
    expect(find.text('Enter classroom code'), findsOneWidget);
    expect(find.text('Send Join Request'), findsOneWidget);
    expect(find.text('CONTINUE LEARNING'), findsNothing);
    expect(find.text('Multiplication: Equal Groups'), findsNothing);
  });

  testWidgets('Pending student dashboard displays Pending Approval and locks resources',
      (tester) async {
    final student = _makeStudent();
    final pendingReq = ClassroomJoinRequestInfo(
      requestId: 'req-1',
      studentId: student.id,
      classroomId: 'cls-5',
      classroomName: 'Class 5A',
      classId: 'class_5',
      code: 'KA-CLS5-A',
      status: 'pending',
      requestedAt: DateTime(2026, 12, 1, 10, 30),
    );

    await tester.pumpWidget(
      _wrap(
        const HomeDashboardScreen(),
        overrides: [
          activeStudentProvider.overrideWith((_) => _FixedStudentNotifier(student)),
          classroomServiceProvider.overrideWithValue(
            _FakeClassroomService(
              StudentEnrollmentState(
                status: ClassroomEnrollmentStatus.pending,
                latestRequest: pendingReq,
              ),
            ),
          ),
          connectivityServiceProvider.overrideWithValue(_FakeConnectivityService()),
          contentRepositoryProvider.overrideWithValue(_FakeContentRepository(const [])),
          progressRepositoryProvider.overrideWithValue(_FakeProgressRepository()),
          syncServiceProvider.overrideWithValue(_FakeSyncService()),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pending Approval'), findsOneWidget);
    expect(find.text('Refresh Status'), findsOneWidget);
    expect(find.text('Cancel Request'), findsOneWidget);
    expect(find.text('CONTINUE LEARNING'), findsNothing);
  });

  testWidgets('Approved student dashboard hides Continue Learning without history and shows Not assessed yet',
      (tester) async {
    final student = _makeStudent(
      classroomId: 'cls-5',
      classroomCode: 'KA-CLS5-A',
      classroomName: 'Class 5A',
    );
    await tester.pumpWidget(
      _wrap(
        const HomeDashboardScreen(),
        overrides: [
          activeStudentProvider.overrideWith((_) => _FixedStudentNotifier(student)),
          classroomServiceProvider.overrideWithValue(
            _FakeClassroomService(
              const StudentEnrollmentState(
                status: ClassroomEnrollmentStatus.approved,
                classroomId: 'cls-5',
                classroomName: 'Class 5A',
                classId: 'class_5',
                code: 'KA-CLS5-A',
              ),
            ),
          ),
          connectivityServiceProvider.overrideWithValue(_FakeConnectivityService()),
          contentRepositoryProvider.overrideWithValue(_FakeContentRepository(const [])),
          progressRepositoryProvider.overrideWithValue(_FakeProgressRepository()),
          syncServiceProvider.overrideWithValue(_FakeSyncService()),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Classroom Joined'), findsOneWidget);
    expect(find.text('Not assessed yet'), findsOneWidget);
    expect(find.text('30%'), findsNothing);
    expect(find.text('CONTINUE LEARNING'), findsNothing);
  });

  testWidgets('Unapproved student is blocked from ContentPacksScreen', (tester) async {
    final student = _makeStudent();
    await tester.pumpWidget(
      _wrap(
        const ContentPacksScreen(),
        overrides: [
          activeStudentProvider.overrideWith((_) => _FixedStudentNotifier(student)),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Teacher Approval Required'), findsOneWidget);
  });
}
