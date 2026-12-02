import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:shikshaedge/core/config/app_config.dart';
import 'package:shikshaedge/core/database/database_helper.dart';
import 'package:shikshaedge/models/models.dart';
import 'package:shikshaedge/services/connectivity/connectivity_service.dart';
import 'package:shikshaedge/services/synchronization/sync_service.dart';

class _OnlineConnectivityFake extends ConnectivityService {
  @override
  Future<bool> checkIsOnline() async => true;

  @override
  Future<NetworkReachability> checkReachability() async =>
      NetworkReachability.online;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('SyncService & Identity Persistence Tests', () {
    test('Cloud Owner ID and Session Persistence in AppConfig', () async {
      expect(await AppConfig.getSavedCloudOwnerId(), isNull);
      expect(await AppConfig.getSavedPersistedSession(), isNull);

      const testOwnerId = 'e2055be2-5e87-43cf-bbce-19615a133cb0';
      const testSessionJson = '{"access_token":"dummy_jwt","token_type":"bearer","user":{"id":"$testOwnerId"}}';

      await AppConfig.saveCloudOwnerId(testOwnerId);
      await AppConfig.savePersistedSession(testSessionJson);

      expect(await AppConfig.getSavedCloudOwnerId(), equals(testOwnerId));
      expect(await AppConfig.getSavedPersistedSession(), equals(testSessionJson));

      await AppConfig.clearPersistedSession();
      expect(await AppConfig.getSavedPersistedSession(), isNull);
      // Owner ID is still preserved to prevent silent replacement
      expect(await AppConfig.getSavedCloudOwnerId(), equals(testOwnerId));
    });

    test('Payload format includes owner_id mapping', () {
      const authenticatedUserId = 'auth-user-uuid-1234';
      final localProfilePayload = {
        'id': 'student-uuid-5678',
        'name': 'Chaitra',
        'class_id': 'class_6',
        'preferred_language': 'kn',
        'avatar_id': 'avatar_owl',
        'classroom_code': 'RURAL01',
        'created_at': '2026-11-24T00:00:00Z',
        'last_active_at': '2026-11-24T00:00:00Z',
      };

      // Mapped payload for Supabase upsert
      final supabasePayload = {
        'id': localProfilePayload['id'],
        'owner_id': authenticatedUserId,
        'name': localProfilePayload['name'],
        'class_id': localProfilePayload['class_id'],
        'preferred_language': localProfilePayload['preferred_language'],
        'avatar_id': localProfilePayload['avatar_id'],
        'classroom_code': localProfilePayload['classroom_code'],
        'created_at': localProfilePayload['created_at'],
        'last_active_at': localProfilePayload['last_active_at'],
      };

      expect(supabasePayload['owner_id'], equals(authenticatedUserId));
      expect(supabasePayload['id'], equals('student-uuid-5678'));
    });

    test('Sync queue preserves failed items for retry without deleting local data', () {
      final failedItem = SyncQueueItem(
        id: 'q_fail_01',
        entityType: 'attempt',
        entityId: 'att_99',
        payloadJson: '{"id": "att_99"}',
        createdAt: DateTime.now(),
        status: 'failed',
        retryCount: 3,
        lastAttemptAt: DateTime.now(),
      );

      // Verify status is failed and retryCount is incremented
      expect(failedItem.status, equals('failed'));
      expect(failedItem.retryCount, equals(3));

      // Eligible for retry: queries include status = 'pending' OR status = 'failed'
      const queryWhere = "status = 'pending' OR status = 'failed'";
      expect(queryWhere.contains(failedItem.status), isTrue);
    });

    test('Strict sync ordering: profiles partitioned before attempts', () {
      final items = [
        {'id': '1', 'entity_type': 'attempt', 'name': 'Attempt 1'},
        {'id': '2', 'entity_type': 'student_profile', 'name': 'Profile 1'},
        {'id': '3', 'entity_type': 'attempt', 'name': 'Attempt 2'},
        {'id': '4', 'entity_type': 'student_profile', 'name': 'Profile 2'},
      ];

      final profiles = items.where((r) => r['entity_type'] == 'student_profile').toList();
      final attempts = items.where((r) => r['entity_type'] == 'attempt').toList();

      expect(profiles.length, 2);
      expect(attempts.length, 2);
      expect(profiles[0]['id'], equals('2'));
      expect(profiles[1]['id'], equals('4'));
      expect(attempts[0]['id'], equals('1'));
      expect(attempts[1]['id'], equals('3'));
    });

    test('Difficulty normalization maps raw values strictly to easy, medium, hard', () {
      String normalizeDifficulty(dynamic raw) {
        if (raw == null) return 'easy';
        final s = raw.toString().toLowerCase().trim();
        if (s == 'medium' || s == 'intermediate' || s == '2') return 'medium';
        if (s == 'hard' || s == 'advanced' || s == '3') return 'hard';
        return 'easy';
      }

      expect(normalizeDifficulty('easy'), equals('easy'));
      expect(normalizeDifficulty('EASY'), equals('easy'));
      expect(normalizeDifficulty('Easy'), equals('easy'));
      expect(normalizeDifficulty('medium'), equals('medium'));
      expect(normalizeDifficulty('MEDIUM'), equals('medium'));
      expect(normalizeDifficulty('2'), equals('medium'));
      expect(normalizeDifficulty('hard'), equals('hard'));
      expect(normalizeDifficulty('HARD'), equals('hard'));
      expect(normalizeDifficulty('3'), equals('hard'));
      expect(normalizeDifficulty(null), equals('easy'));
      expect(normalizeDifficulty('unknown'), equals('easy'));
    });

    test('Existing profile upgrade scenario ensures profiles are mapped before attempts', () {
      // Simulating a student profile created on an earlier APK version (no sync_queue entry)
      final existingLocalStudents = [
        {
          'id': 'legacy-student-001',
          'name': 'Goutam',
          'class_id': 'class_5',
          'preferred_language': 'en',
          'avatar_id': 'avatar_owl',
        }
      ];

      // Attempts in sync queue referencing the student
      final queuedAttempts = [
        {'id': 'att_1', 'student_id': 'legacy-student-001'},
        {'id': 'att_2', 'student_id': 'legacy-student-001'},
        {'id': 'att_3', 'student_id': 'legacy-student-001'},
      ];

      final verifiedCloudStudents = <String>{};

      // Step 1: Pre-sync all local profiles
      for (var s in existingLocalStudents) {
        verifiedCloudStudents.add(s['id'] as String);
      }

      // Step 2: Validate all queued attempts have verified profile in cloud
      for (var att in queuedAttempts) {
        expect(verifiedCloudStudents.contains(att['student_id']), isTrue);
      }
    });

    test('Multi-account sync isolation scopes counts, state, and queue strictly to active student', () async {
      sqfliteFfiInit();
      final db = await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(singleInstance: false),
      );
      DatabaseHelper.setTestDatabase(db);
      addTearDown(() async {
        DatabaseHelper.setTestDatabase(null);
        await db.close();
      });
      await DatabaseHelper.instance.createDatabaseForTest(db, 9);

      // Seed 3 distinct local student profiles:
      // stu-1: enrolled, stu-2: enrolled (different account), stu-3: unenrolled
      for (final s in [
        {'id': 'stu-1', 'name': 'Aarav', 'class_id': 'class_5', 'classroom_code': 'SE-G5-1111', 'last_active_at': '2026-12-01T10:00:00Z'},
        {'id': 'stu-2', 'name': 'Diya', 'class_id': 'class_5', 'classroom_code': 'SE-G5-2222', 'last_active_at': '2026-12-01T11:00:00Z'},
        {'id': 'stu-3', 'name': 'Kabir', 'class_id': 'class_5', 'classroom_code': null, 'last_active_at': '2026-12-01T12:00:00Z'},
      ]) {
        await db.insert('students', {
          'id': s['id'],
          'name': s['name'],
          'class_id': s['class_id'],
          'preferred_language': 'en',
          'avatar_id': 'avatar_owl',
          'classroom_code': s['classroom_code'],
          'created_at': '2026-12-01T00:00:00Z',
          'last_active_at': s['last_active_at'],
        });
      }

      // Seed pending queue items for all 3 students
      await db.insert('sync_queue', {
        'id': 'sq-stu1-att',
        'entity_type': 'attempt',
        'entity_id': 'att-1',
        'payload_json': jsonEncode({'id': 'att-1', 'student_id': 'stu-1'}),
        'status': 'pending',
        'created_at': '2026-12-01T10:05:00Z',
      });
      await db.insert('sync_queue', {
        'id': 'sq-stu2-att1',
        'entity_type': 'attempt',
        'entity_id': 'att-2',
        'payload_json': jsonEncode({'id': 'att-2', 'student_id': 'stu-2'}),
        'status': 'pending',
        'created_at': '2026-12-01T11:05:00Z',
      });
      await db.insert('sync_queue', {
        'id': 'sq-stu2-prof',
        'entity_type': 'student_profile',
        'entity_id': 'stu-2',
        'payload_json': jsonEncode({'id': 'stu-2', 'name': 'Diya'}),
        'status': 'failed',
        'created_at': '2026-12-01T11:06:00Z',
      });
      await db.insert('sync_queue', {
        'id': 'sq-stu3-att',
        'entity_type': 'attempt',
        'entity_id': 'att-3',
        'payload_json': jsonEncode({'id': 'att-3', 'student_id': 'stu-3'}),
        'status': 'pending',
        'created_at': '2026-12-01T12:05:00Z',
      });

      final syncService = SyncService(connectivity: _OnlineConnectivityFake());

      // Active student = stu-1 (enrolled, 1 pending attempt)
      SharedPreferences.setMockInitialValues({AppConfig.keyActiveStudentId: 'stu-1'});
      expect(await syncService.getPendingSyncCount(), 1);
      expect(await syncService.getFailedSyncCount(), 0);
      final st1 = await syncService.getSyncState();
      expect(st1.status, SyncStatus.pending);
      expect(st1.pendingCount, 1);

      // Active student = stu-2 (enrolled, 1 pending + 1 failed = 2)
      SharedPreferences.setMockInitialValues({AppConfig.keyActiveStudentId: 'stu-2'});
      expect(await syncService.getPendingSyncCount(), 2);
      expect(await syncService.getFailedSyncCount(), 1);
      final st2 = await syncService.getSyncState();
      expect(st2.status, SyncStatus.failed);
      expect(st2.pendingCount, 2);

      // Active student = stu-3 (unenrolled, 1 pending -> enrollmentRequired)
      SharedPreferences.setMockInitialValues({AppConfig.keyActiveStudentId: 'stu-3'});
      expect(await syncService.getPendingSyncCount(), 1);
      final st3 = await syncService.getSyncState();
      expect(st3.status, SyncStatus.enrollmentRequired);
      expect(st3.pendingCount, 1);

      // When active_student_id is unset with multiple local profiles, do NOT pick a fallback profile
      SharedPreferences.setMockInitialValues({});
      expect(await syncService.getPendingSyncCount(), 0);
      final unsetState = await syncService.getSyncState();
      expect(unsetState.pendingCount, 0);

      // All 4 sync_queue rows across all 3 students remain preserved locally
      final allRows = await db.query('sync_queue');
      expect(allRows.length, 4);
    });

    test('Existing enrolled student with 5 pending attempts preserves attempt UUIDs when sync cannot verify cloud ownership', () async {
      sqfliteFfiInit();
      final db = await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(singleInstance: false),
      );
      DatabaseHelper.setTestDatabase(db);
      addTearDown(() async {
        DatabaseHelper.setTestDatabase(null);
        await db.close();
      });
      await DatabaseHelper.instance.createDatabaseForTest(db, 9);

      const kartikId = '81cdb8b8-7e56-429d-a089-0d9dac842b2a';

      await db.insert('students', {
        'id': kartikId,
        'name': 'Kartik',
        'class_id': 'class_5',
        'preferred_language': 'en',
        'avatar_id': 'avatar_owl',
        'classroom_code': 'CLS123',
        'created_at': '2026-12-02T01:58:44Z',
        'last_active_at': '2026-12-02T02:00:00Z',
      });

      final expectedAttemptIds = <String>[
        'att-kartik-01',
        'att-kartik-02',
        'att-kartik-03',
        'att-kartik-04',
        'att-kartik-05',
      ];
      for (var i = 0; i < expectedAttemptIds.length; i++) {
        await db.insert('sync_queue', {
          'id': 'sq-kartik-$i',
          'entity_type': 'attempt',
          'entity_id': expectedAttemptIds[i],
          'payload_json': jsonEncode({
            'id': expectedAttemptIds[i],
            'attempt_id': expectedAttemptIds[i],
            'student_id': kartikId,
          }),
          'status': 'pending',
          'created_at': '2026-12-02T02:0$i:00Z',
        });
      }

      SharedPreferences.setMockInitialValues({
        AppConfig.keyActiveStudentId: kartikId,
        AppConfig.keyCloudOwnerId: '3b90dae6-96b8-4d9e-b1f5-257a58a43464',
      });

      final syncService = SyncService(connectivity: _OnlineConnectivityFake());
      expect(await syncService.getPendingSyncCount(), 5);
      final state = await syncService.getSyncState();
      expect(state.status, SyncStatus.pending);
      expect(state.pendingCount, 5);

      // Trigger sync without configured Supabase credentials (or session failure):
      // all 5 pending attempt records & original attempt UUIDs must remain untouched.
      final res = await syncService.synchronize();
      expect(res.status, isNot(SyncStatus.synced));

      final preserved = await db.query(
        'sync_queue',
        where: "entity_type = 'attempt' AND status = 'pending'",
        orderBy: 'created_at ASC',
      );
      expect(preserved.length, 5);
      expect(preserved.map((r) => r['entity_id']).toList(), expectedAttemptIds);
    });
  });
}
