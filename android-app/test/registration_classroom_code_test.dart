import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shikshaedge/core/localization/app_localizations.dart';
import 'package:shikshaedge/core/theme/app_theme.dart';
import 'package:shikshaedge/features/content_packs/content_packs_screen.dart';
import 'package:shikshaedge/features/dashboard/home_dashboard_screen.dart';
import 'package:shikshaedge/features/student_profile/registration_screen.dart';
import 'package:shikshaedge/models/models.dart';
import 'package:shikshaedge/repositories/content_repository.dart';
import 'package:shikshaedge/repositories/progress_repository.dart';
import 'package:shikshaedge/repositories/student_repository.dart';
import 'package:shikshaedge/services/bundles/bundle_manager_service.dart';
import 'package:shikshaedge/services/classroom/classroom_service.dart';
import 'package:shikshaedge/services/connectivity/connectivity_service.dart';
import 'package:shikshaedge/services/synchronization/sync_service.dart';
import 'package:shikshaedge/shared/providers/app_providers.dart';

class _FakeConnectivityService extends ConnectivityService {
  _FakeConnectivityService({
    NetworkReachability reachability = NetworkReachability.online,
    String transport = 'wifi',
  }) : super(startListening: false) {
    statusNotifier.value = ConnectivitySnapshot(
      reachability: reachability,
      transport: transport,
      updatedAt: DateTime.now(),
    );
  }

  @override
  Future<ConnectivitySnapshot> refreshStatus() async => statusNotifier.value;

  @override
  Future<bool> checkIsOnline() async => statusNotifier.value.hasInternet;

  @override
  Future<NetworkReachability> checkReachability() async =>
      statusNotifier.value.reachability;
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

  @override
  Future<RealtimeChannel?> subscribeToEnrollmentUpdates(
    Student student,
    void Function() onChange,
  ) async =>
      null;
}

class _FakeContentRepository extends ContentRepository {
  final List<Subject> subjects;
  _FakeContentRepository(this.subjects);

  @override
  Future<List<Subject>> getSubjectsForClass(String classId) async => subjects;
}

class _FakeProgressRepository extends ProgressRepository {
  final Map<String, dynamic>? lastLesson;
  final double overallMastery;
  final bool hasEvidence;

  _FakeProgressRepository({
    this.lastLesson,
    this.overallMastery = 0.0,
    this.hasEvidence = false,
  });

  @override
  Future<StudentAnalytics> getAnalyticsForStudent(String studentId) async {
    return StudentAnalytics(
      overallMastery: overallMastery,
      hasAssessmentEvidence: hasEvidence,
      totalAttempts: hasEvidence ? 3 : 0,
      correctAttempts: hasEvidence ? 2 : 0,
      accuracyPercentage: hasEvidence ? 66.7 : 0.0,
      streakDays: hasEvidence ? 1 : 0,
      completedLessonsCount: lastLesson != null ? 1 : 0,
      topicSummaries: const [],
      recentAttempts: const [],
      masteryHistorySpots: const [],
    );
  }

  @override
  Future<Map<String, dynamic>?> getLastStartedLesson(String studentId) async =>
      lastLesson;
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

class _FakeBundleManagerService extends BundleManagerService {
  final InstalledBundleInfo? installedBundle;
  final InstalledAudioBundleInfo? installedAudio;
  final BundleCatalogItem? remoteCatalog;
  final AudioBundleCatalogItem? remoteAudioCatalog;

  _FakeBundleManagerService({
    this.installedBundle,
    this.installedAudio,
    this.remoteCatalog,
    this.remoteAudioCatalog,
  }) : super(
          connectivity: _FakeConnectivityService(),
          syncService: SyncService(autoSync: false),
        );

  @override
  Future<InstalledBundleInfo?> getInstalledBundle(String classId) async =>
      installedBundle;

  @override
  Future<InstalledAudioBundleInfo?> getInstalledAudioBundle(String classId) async =>
      installedAudio;

  @override
  Future<BundleCatalogItem?> fetchBundleForClass(String classId) async =>
      remoteCatalog;

  @override
  Future<AudioBundleCatalogItem?> fetchAudioBundleForClass(String classId) async =>
      remoteAudioCatalog;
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

  @override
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
    username: 'ananya_5a',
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

  testWidgets('Unapproved student with working internet shows Online badge and Join Your Classroom',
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
          connectivityServiceProvider.overrideWithValue(
            _FakeConnectivityService(reachability: NetworkReachability.online),
          ),
          contentRepositoryProvider.overrideWithValue(_FakeContentRepository(const [])),
          progressRepositoryProvider.overrideWithValue(_FakeProgressRepository()),
          syncServiceProvider.overrideWithValue(_FakeSyncService()),
          bundleManagerServiceProvider.overrideWithValue(_FakeBundleManagerService()),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Online'), findsOneWidget);
    expect(find.text('Offline'), findsNothing);
    expect(find.text('Join Your Classroom'), findsOneWidget);
    expect(find.text('Enter classroom code'), findsOneWidget);
    expect(find.text('Send Join Request'), findsOneWidget);
    expect(find.text('0 Days'), findsOneWidget);
    expect(find.text('Not assessed'), findsOneWidget);
    expect(find.text('Adaptive Quiz'), findsOneWidget);
    expect(find.text('Locked'), findsOneWidget);
    expect(find.text('CONTINUE LEARNING'), findsNothing);
  });

  testWidgets('Internet working with Supabase unreachable shows Server unavailable',
      (tester) async {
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
          connectivityServiceProvider.overrideWithValue(
            _FakeConnectivityService(
              reachability: NetworkReachability.internetOnlySupabaseUnreachable,
            ),
          ),
          contentRepositoryProvider.overrideWithValue(_FakeContentRepository(const [])),
          progressRepositoryProvider.overrideWithValue(_FakeProgressRepository()),
          syncServiceProvider.overrideWithValue(_FakeSyncService()),
          bundleManagerServiceProvider.overrideWithValue(_FakeBundleManagerService()),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Server unavailable'), findsOneWidget);
  });

  testWidgets('Pending student dashboard displays Pending Teacher Approval and locks resources',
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
          bundleManagerServiceProvider.overrideWithValue(_FakeBundleManagerService()),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pending Teacher Approval'), findsOneWidget);
    expect(find.text('Refresh Status'), findsOneWidget);
    expect(find.text('Cancel Request'), findsOneWidget);
    expect(find.text('CONTINUE LEARNING'), findsNothing);
  });

  testWidgets('Approved student without curriculum sees one-time Classroom Approved! popup and normal dashboard',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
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
          bundleManagerServiceProvider.overrideWithValue(
            _FakeBundleManagerService(
              installedBundle: null,
              remoteCatalog: BundleCatalogItem(
                bundleId: 'bundle_class_05_v1_2',
                classId: 'class_5',
                version: '1.2.0',
                storagePath: 'class_05/v1.2.0/class_05.zip',
                fileSizeBytes: 64944,
                sha256Hash: 'abc',
                chapterCount: 12,
                questionCount: 180,
                revisionPageCount: 12,
                audioCount: 0,
                curriculumCoverage: 'Part 1',
                includedSubjects: const [
                  'Mathematics',
                  'Environmental Studies',
                  'English (SL)',
                  'Kannada (FL)',
                ],
                status: 'published',
              ),
              remoteAudioCatalog: AudioBundleCatalogItem(
                bundleId: 'bundle_class_05_audio_v1_2',
                classId: 'class_5',
                version: '1.2.0',
                compatibleCurriculumVersion: '1.2.0',
                storagePath: 'class_05/v1.2.0/audio/class_05_audio.zip',
                fileSizeBytes: 6809802,
                extractedSizeBytes: 6905533,
                sha256Hash: 'def',
                audioCount: 36,
                supportedLanguages: const ['en', 'kn', 'hi'],
                status: 'published',
              ),
            ),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Classroom Approved!'), findsOneWidget);
    expect(find.text('Download Resources'), findsOneWidget);
    await tester.tap(find.text('Later'));
    await tester.pumpAndSettle();

    expect(find.text('Classroom Approved!'), findsNothing);
    expect(find.text('Download'), findsOneWidget);
    expect(find.text('4 Available'), findsOneWidget);
    expect(find.text('Mathematics'), findsOneWidget);
    expect(find.text('Download Required'), findsNWidgets(4));
    expect(find.text('Adaptive Quiz'), findsOneWidget);
    expect(find.text('Not assessed'), findsOneWidget);
    expect(find.text('CONTINUE LEARNING'), findsNothing);
  });

  testWidgets('Approved student with installed curriculum sees actual subjects and optional audio prompt',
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
          contentRepositoryProvider.overrideWithValue(
            _FakeContentRepository([
              Subject(
                id: 'c05_math',
                classId: 'class_5',
                name: 'Mathematics',
                nameKn: 'ಗಣಿತ',
                iconName: 'calculate',
                colorHex: '#4F46E5',
                orderIndex: 1,
              ),
            ]),
          ),
          progressRepositoryProvider.overrideWithValue(_FakeProgressRepository()),
          syncServiceProvider.overrideWithValue(_FakeSyncService()),
          bundleManagerServiceProvider.overrideWithValue(
            _FakeBundleManagerService(
              installedBundle: InstalledBundleInfo(
                classId: 'class_5',
                bundleId: 'bundle_class_05_v1_2',
                version: '1.2.0',
                sha256Hash: 'abc',
                fileSizeBytes: 64944,
                localDir: '/tmp/class_5',
                chapterCount: 12,
                questionCount: 180,
                curriculumCoverage: 'Part 1',
                includedSubjects: const ['Mathematics'],
                status: 'installed',
                installedAt: '2026-12-01T00:00:00Z',
              ),
              installedAudio: null,
            ),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('1 Available'), findsOneWidget);
    expect(find.text('Mathematics'), findsOneWidget);
    expect(find.text('Download Audio Lectures'), findsOneWidget);
    expect(find.text('Skip for Now'), findsOneWidget);
    expect(find.text('Not assessed'), findsOneWidget);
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

  testWidgets('Approved student with genuine lesson & assessment shows Continue Learning and mastery',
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
          contentRepositoryProvider.overrideWithValue(
            _FakeContentRepository([
              Subject(
                id: 'c05_math',
                classId: 'class_5',
                name: 'Mathematics',
                nameKn: 'ಗಣಿತ',
                iconName: 'calculate',
                colorHex: '#4F46E5',
                orderIndex: 1,
              ),
            ]),
          ),
          progressRepositoryProvider.overrideWithValue(
            _FakeProgressRepository(
              lastLesson: {
                'lesson_id': 'c05_math_ch01_l1',
                'lesson_title': 'The Fish Tale',
                'lesson_title_kn': 'ಮೀನಿನ ಕಥೆ',
              },
              overallMastery: 0.72,
              hasEvidence: true,
            ),
          ),
          syncServiceProvider.overrideWithValue(_FakeSyncService()),
          bundleManagerServiceProvider.overrideWithValue(
            _FakeBundleManagerService(
              installedBundle: InstalledBundleInfo(
                classId: 'class_5',
                bundleId: 'bundle_class_05_v1_2',
                version: '1.2.0',
                sha256Hash: 'abc',
                fileSizeBytes: 64944,
                localDir: '/tmp/class_5',
                chapterCount: 12,
                questionCount: 180,
                curriculumCoverage: 'Part 1',
                includedSubjects: const ['Mathematics'],
                status: 'installed',
                installedAt: '2026-12-01T00:00:00Z',
              ),
              installedAudio: null,
            ),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('CONTINUE LEARNING'), findsOneWidget);
    expect(find.text('The Fish Tale'), findsOneWidget);
    expect(find.text('72%'), findsOneWidget);
    expect(find.text('1 Days'), findsOneWidget);
  });
}
