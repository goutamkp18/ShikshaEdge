import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/config/app_config.dart';
import '../../core/database/database_helper.dart';
import '../connectivity/connectivity_service.dart';

enum SyncStatus {
  offline,
  pending,
  syncing,
  synced,
  partial,
  failed,
  enrollmentRequired,
  unconfigured,
}

class SyncMetrics {
  final int recordsAttempted;
  final int recordsSynced;
  final int recordsFailed;
  final int jsonPayloadBytes;
  final int syncDurationMs;
  final double payloadTransferRateKbps;
  final DateTime? lastSyncedAt;

  const SyncMetrics({
    this.recordsAttempted = 0,
    this.recordsSynced = 0,
    this.recordsFailed = 0,
    this.jsonPayloadBytes = 0,
    this.syncDurationMs = 0,
    this.payloadTransferRateKbps = 0.0,
    this.lastSyncedAt,
  });
}

class SyncResult {
  final SyncStatus status;
  final int pendingCount;
  final int syncedCount;
  final int localOnlyCount;
  final String message;
  final String? authenticatedOwnerId;
  final SyncMetrics? metrics;

  SyncResult({
    required this.status,
    required this.pendingCount,
    this.syncedCount = 0,
    this.localOnlyCount = 0,
    required this.message,
    this.authenticatedOwnerId,
    this.metrics,
  });
}

class SyncService {
  final DatabaseHelper _dbHelper;
  final ConnectivityService _connectivity;
  SupabaseClient? _supabaseClient;
  StreamSubscription<bool>? _connectivitySubscription;
  bool _isSynchronizing = false;
  SyncResult? _lastSyncResult;
  SyncMetrics? _lastMetrics;
  final List<String> _diagnosticLogs = [];

  SyncResult? get lastSyncResult => _lastSyncResult;
  SyncMetrics? get lastMetrics => _lastMetrics;
  List<String> get diagnosticLogs => List.unmodifiable(_diagnosticLogs);

  void _log(String message) {
    final now = DateTime.now();
    final timeStr = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}';
    final entry = '[$timeStr] $message';
    _diagnosticLogs.add(entry);
    if (_diagnosticLogs.length > 50) {
      _diagnosticLogs.removeAt(0);
    }
    debugPrint('[SyncService] $message');
  }

  SyncService({
    DatabaseHelper? dbHelper,
    ConnectivityService? connectivity,
    SupabaseClient? supabaseClient,
    bool autoSync = true,
  })  : _dbHelper = dbHelper ?? DatabaseHelper.instance,
        _connectivity = connectivity ?? ConnectivityService(),
        _supabaseClient = supabaseClient {
    if (autoSync) {
      _startAutoSyncListener();
    }
  }

  void _startAutoSyncListener() {
    _connectivitySubscription = _connectivity.isOnlineStream.listen((isOnline) {
      if (isOnline && !_isSynchronizing) {
        synchronize();
      }
    });
  }

  void dispose() {
    _connectivitySubscription?.cancel();
  }

  /// Logs errors with full PostgREST diagnostics without exposing secret keys/tokens
  void _logError(String operation, dynamic error) {
    if (error is PostgrestException) {
      _log('PostgREST Error in $operation: Code ${error.code}: ${error.message} (Hint: ${error.hint ?? "none"})');
      debugPrint('[SyncService][$operation] PostgREST Error:');
      debugPrint('  Status/Code: ${error.code}');
      debugPrint('  Message: ${error.message}');
      debugPrint('  Details: ${error.details}');
      debugPrint('  Hint: ${error.hint}');
    } else {
      _log('Error in $operation: $error');
      debugPrint('[SyncService][$operation] Error: $error');
    }
  }

  /// Extracts clean, informative message for PostgREST errors
  String _extractPostgrestErrorMessage(dynamic error) {
    if (error is PostgrestException) {
      final code = error.code ?? '';
      if (code == '42501') {
        return 'Permission check failed (RLS 42501). Profile must be synced first.';
      }
      if (code == '23503') {
        return 'Referenced student ID does not exist in cloud database (FK 23503).';
      }
      if (code == '23514') {
        return 'Check constraint failed (${error.message}).';
      }
      if (code == '23505') {
        return 'Duplicate record detected on server.';
      }
      return 'Server error ($code: ${error.message})';
    }
    return _toUserFriendlyError(error);
  }

  /// Strictly normalizes question difficulty to Postgres check constraint requirements
  String _normalizeDifficulty(dynamic raw) {
    if (raw == null) return 'easy';
    final s = raw.toString().toLowerCase().trim();
    if (s == 'medium' || s == 'intermediate' || s == '2') return 'medium';
    if (s == 'hard' || s == 'advanced' || s == '3') return 'hard';
    return 'easy';
  }

  String _toUserFriendlyError(dynamic error) {
    final errStr = error.toString().toLowerCase();
    if (errStr.contains('socketexception') ||
        errStr.contains('failed host lookup') ||
        errStr.contains('no address associated with hostname') ||
        errStr.contains('network is unreachable') ||
        errStr.contains('connection refused') ||
        errStr.contains('connection timed out') ||
        errStr.contains('handshakeexception') ||
        errStr.contains('errno = 7')) {
      return 'Unable to reach cloud server. Please check internet connection.';
    }
    if (errStr.contains('anonymous_provider_disabled') ||
        errStr.contains('invalid api key') ||
        errStr.contains('jwt')) {
      return 'Cloud service is currently undergoing maintenance. Local progress is safe.';
    }
    if (errStr.contains('restoration failed') || errStr.contains('cannot silently replace')) {
      return 'Cloud identity could not be verified. Local learning data remains secure.';
    }
    return 'Unable to complete cloud sync. All learning progress is preserved locally.';
  }

  /// Resolves the active student ID strictly from the explicit active-student
  /// session key without falling back to arbitrary local profiles.
  Future<String?> _resolveExplicitActiveStudentId(Database db) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final activeId = prefs.getString(AppConfig.keyActiveStudentId)?.trim();
      if (activeId != null && activeId.isNotEmpty) {
        final rows = await db.query(
          'students',
          columns: ['id'],
          where: 'id = ?',
          whereArgs: [activeId],
          limit: 1,
        );
        if (rows.isNotEmpty) return activeId;
      }
    } catch (_) {
      // Treat unreadable preferences as unverified for cloud sync
    }
    return null;
  }

  Future<String?> _resolveActiveStudentId(Database db) async {
    final explicitId = await _resolveExplicitActiveStudentId(db);
    if (explicitId != null) return explicitId;

    // Local-only fallback when a single legacy profile exists without active_student_id
    final fallback = await db.query(
      'students',
      columns: ['id'],
      orderBy: 'last_active_at DESC',
      limit: 2,
    );
    if (fallback.length == 1) {
      return fallback.first['id'] as String?;
    }
    return null;
  }

  static bool doesQueueRowBelongToStudent(
    Map<String, dynamic> row,
    String activeStudentId,
  ) {
    final entityType = (row['entity_type'] as String?) ?? '';
    final entityId = (row['entity_id'] as String?) ?? '';
    try {
      final raw = row['payload_json'] as String?;
      if (raw != null && raw.isNotEmpty) {
        final decoded = json.decode(raw);
        if (decoded is Map<String, dynamic>) {
          if (entityType == 'student_profile') {
            final pid = (decoded['id'] as String?) ?? entityId;
            return pid == activeStudentId;
          }
          final sid = decoded['student_id'] as String?;
          if (sid != null && sid.isNotEmpty) {
            return sid == activeStudentId;
          }
        }
      }
    } catch (_) {
      // Fall back to entity_id check below for student_profile
    }
    return entityType == 'student_profile' && entityId == activeStudentId;
  }

  Future<int> _countQueueForActiveStudent(List<String> statuses) async {
    final db = await _dbHelper.database;
    final activeStudentId = await _resolveActiveStudentId(db);
    if (activeStudentId == null) return 0;

    final placeholders = List.filled(statuses.length, '?').join(', ');
    final rows = await db.query(
      'sync_queue',
      columns: ['entity_type', 'entity_id', 'payload_json'],
      where: 'status IN ($placeholders)',
      whereArgs: statuses,
    );
    return rows.where((r) => doesQueueRowBelongToStudent(r, activeStudentId)).length;
  }

  Future<int> getPendingSyncCount() async {
    return _countQueueForActiveStudent(const ['pending', 'failed']);
  }

  Future<int> getFailedSyncCount() async {
    return _countQueueForActiveStudent(const ['failed']);
  }

  Future<int> getLocalOnlySyncCount() async {
    return _countQueueForActiveStudent(const ['local_only']);
  }

  /// Resolves the authoritative class_id from local SQLite questions -> topics -> subjects.
  /// Falls back to explicit payload class_id or canonical prefix if question is not locally installed.
  Future<String?> _resolveTrustedContentClassId(
    Database db,
    String questionId,
    String? fallbackClassId,
  ) async {
    if (questionId.isNotEmpty) {
      final rows = await db.rawQuery('''
        SELECT s.class_id
        FROM questions q
        INNER JOIN topics t ON q.topic_id = t.id
        INNER JOIN subjects s ON t.subject_id = s.id
        WHERE q.id = ?
        LIMIT 1
      ''', [questionId]);
      if (rows.isNotEmpty && rows.first['class_id'] != null) {
        return rows.first['class_id'] as String;
      }
    }
    if (fallbackClassId != null && fallbackClassId.isNotEmpty) {
      return fallbackClassId;
    }
    if (questionId.startsWith('c03_')) return 'class_3';
    if (questionId.startsWith('c04_')) return 'class_4';
    if (questionId.startsWith('c05_')) return 'class_5';
    if (questionId.startsWith('c06_') || questionId.startsWith('q_')) return 'class_6';
    if (questionId.startsWith('c07_')) return 'class_7';
    return null;
  }

  /// Check current synchronization state
  Future<SyncResult> getSyncState() async {
    final pending = await getPendingSyncCount();
    final failed = await getFailedSyncCount();
    final localOnly = await getLocalOnlySyncCount();
    final isOnline = await _connectivity.checkIsOnline();

    final db = await _dbHelper.database;
    bool activeHasClassroom = false;
    final activeStudentId = await _resolveActiveStudentId(db);
    final stu = activeStudentId == null
        ? const <Map<String, dynamic>>[]
        : await db.query(
            'students',
            columns: ['classroom_code', 'classroom_id'],
            where: 'id = ?',
            whereArgs: [activeStudentId],
            limit: 1,
          );
    if (stu.isNotEmpty) {
      final code = stu.first['classroom_code'] as String?;
      final cid = stu.first['classroom_id'] as String?;
      activeHasClassroom = (code != null && code.trim().isNotEmpty) ||
          (cid != null && cid.trim().isNotEmpty);
    }

    final url = await AppConfig.getSavedSupabaseUrl();
    final anonKey = await AppConfig.getSavedSupabaseAnonKey();

    if (url == null || url.isEmpty || anonKey == null || anonKey.isEmpty) {
      return SyncResult(
        status: SyncStatus.unconfigured,
        pendingCount: pending,
        localOnlyCount: localOnly,
        metrics: _lastMetrics,
        message: 'All learning progress is securely stored offline.',
      );
    }

    if (!activeHasClassroom) {
      return SyncResult(
        status: SyncStatus.enrollmentRequired,
        pendingCount: pending,
        localOnlyCount: localOnly,
        metrics: _lastMetrics,
        message: 'Classroom code required before syncing academic progress.',
      );
    }

    if (!isOnline) {
      return SyncResult(
        status: SyncStatus.offline,
        pendingCount: pending,
        localOnlyCount: localOnly,
        metrics: _lastMetrics,
        message: pending > 0 ? '$pending records waiting to sync.' : 'Offline mode active. Learning is ready.',
      );
    }

    // If the last synchronization failed or partially succeeded, reflect it accurately
    if (_lastSyncResult != null &&
        (_lastSyncResult!.status == SyncStatus.failed || _lastSyncResult!.status == SyncStatus.partial)) {
      return SyncResult(
        status: _lastSyncResult!.status,
        pendingCount: pending,
        syncedCount: _lastSyncResult!.syncedCount,
        localOnlyCount: localOnly,
        metrics: _lastMetrics,
        message: _lastSyncResult!.message,
      );
    }

    if (failed > 0) {
      return SyncResult(
        status: SyncStatus.failed,
        pendingCount: pending,
        localOnlyCount: localOnly,
        metrics: _lastMetrics,
        message: '$failed records could not be synced. Tap below to retry.',
      );
    }

    if (pending > 0) {
      return SyncResult(
        status: SyncStatus.pending,
        pendingCount: pending,
        localOnlyCount: localOnly,
        metrics: _lastMetrics,
        message: '$pending records ready to synchronize.',
      );
    }

    return SyncResult(
      status: SyncStatus.synced,
      pendingCount: 0,
      localOnlyCount: localOnly,
      metrics: _lastMetrics,
      message: 'All academic progress synchronized with cloud.',
    );
  }

  /// Restores an existing session or creates a new anonymous session.
  /// Strict rule: If an identity was previously created on this device,
  /// do NOT silently create a new one if session restoration fails.
  Future<User> getOrCreateAuthenticatedUser(SupabaseClient client) async {
    // 1. Check if current client in-memory session is already valid
    final inMemoryUser = client.auth.currentUser;
    final inMemorySession = client.auth.currentSession;
    if (inMemoryUser != null && inMemorySession != null) {
      debugPrint('[SyncService] Using active in-memory session for UID: ${inMemoryUser.id}');
      await AppConfig.saveCloudOwnerId(inMemoryUser.id);
      await AppConfig.savePersistedSession(json.encode(inMemorySession.toJson()));
      return inMemoryUser;
    }

    final savedOwnerId = await AppConfig.getSavedCloudOwnerId();
    final savedSessionJson = await AppConfig.getSavedPersistedSession();

    // 2. If a session was previously saved, attempt to recover it
    if (savedSessionJson != null && savedSessionJson.isNotEmpty) {
      try {
        debugPrint('[SyncService] Recovering saved session for expected owner: $savedOwnerId');
        final res = await client.auth.recoverSession(savedSessionJson);
        final restoredUser = res.user ?? client.auth.currentUser;
        final restoredSession = res.session ?? client.auth.currentSession;

        if (restoredUser != null) {
          if (savedOwnerId != null && restoredUser.id != savedOwnerId) {
            throw Exception('Restored cloud identity mismatch ($savedOwnerId vs ${restoredUser.id}).');
          }
          await AppConfig.saveCloudOwnerId(restoredUser.id);
          if (restoredSession != null) {
            await AppConfig.savePersistedSession(json.encode(restoredSession.toJson()));
          }
          debugPrint('[SyncService] Successfully restored session for UID: ${restoredUser.id}');
          return restoredUser;
        }
      } catch (e) {
        _logError('auth.recoverSession', e);
        if (savedOwnerId != null) {
          throw Exception('Existing cloud identity ($savedOwnerId) restoration failed: ${e.toString()}. Cannot silently replace identity.');
        }
      }
    }

    // 3. If an identity was previously registered on this device, do NOT silently replace it
    if (savedOwnerId != null && savedOwnerId.isNotEmpty) {
      throw Exception('Device is bound to cloud identity $savedOwnerId, but authentication session could not be restored. Cannot silently replace cloud identity.');
    }

    // 4. First cloud connection for this device: authenticate anonymously
    debugPrint('[SyncService] Creating new anonymous authentication session...');
    final authResponse = await client.auth.signInAnonymously();
    final newUser = authResponse.user;
    final newSession = authResponse.session;

    if (newUser == null) {
      throw Exception('Supabase anonymous sign-in failed: no user returned.');
    }

    debugPrint('[SyncService] Successfully signed in anonymously as UID: ${newUser.id}');

    // Securely persist new identity and session across restarts
    await AppConfig.saveCloudOwnerId(newUser.id);
    if (newSession != null) {
      await AppConfig.savePersistedSession(json.encode(newSession.toJson()));
    }

    return newUser;
  }

  /// Perform synchronization of queued records with strict ordering and security
  Future<SyncResult> synchronize() async {
    if (_isSynchronizing) {
      final pendingCount = await getPendingSyncCount();
      return SyncResult(
        status: SyncStatus.syncing,
        pendingCount: pendingCount,
        message: 'Synchronization already in progress...',
      );
    }
    _isSynchronizing = true;
    String? lastServerErrorMessage;

    try {
      final pendingCount = await getPendingSyncCount();
      _log('Starting synchronization. Pending items: $pendingCount');
      final isOnline = await _connectivity.checkIsOnline();

      if (!isOnline) {
        _log('Device is offline. Aborting sync.');
        final res = SyncResult(
          status: SyncStatus.offline,
          pendingCount: pendingCount,
          message: 'Internet connection is unavailable. Progress saved locally.',
        );
        _lastSyncResult = res;
        return res;
      }

      final url = await AppConfig.getSavedSupabaseUrl();
      final anonKey = await AppConfig.getSavedSupabaseAnonKey();

      if (url == null || url.isEmpty || anonKey == null || anonKey.isEmpty) {
        final res = SyncResult(
          status: SyncStatus.unconfigured,
          pendingCount: pendingCount,
          message: 'Supabase backend credentials not set. Offline mode continues.',
        );
        _lastSyncResult = res;
        return res;
      }

      // Initialize Supabase client dynamically if needed
      try {
        _supabaseClient ??= SupabaseClient(url, anonKey);
      } catch (e) {
        _logError('client.init', e);
        final res = SyncResult(
          status: SyncStatus.failed,
          pendingCount: pendingCount,
          message: _toUserFriendlyError(e),
        );
        _lastSyncResult = res;
        return res;
      }

      // Authenticate using Supabase Anonymous Authentication
      final User authenticatedUser;
      try {
        authenticatedUser = await getOrCreateAuthenticatedUser(_supabaseClient!);
      } catch (authError) {
        _logError('auth.signInAnonymously', authError);
        final res = SyncResult(
          status: SyncStatus.failed,
          pendingCount: pendingCount,
          message: _toUserFriendlyError(authError),
        );
        _lastSyncResult = res;
        return res;
      }

      final db = await _dbHelper.database;
      final stopwatch = Stopwatch()..start();
      int syncedSuccess = 0;
      int recordsAttempted = 0;
      int recordsFailed = 0;
      int jsonPayloadBytes = 0;
      bool hasUnenrolledStudent = false;

      // =========================================================================
      // STEP 1: Verify explicit active student & cloud ownership before any upload
      // =========================================================================
      final activeStudentId = await _resolveExplicitActiveStudentId(db);
      if (activeStudentId == null) {
        stopwatch.stop();
        final res = SyncResult(
          status: SyncStatus.failed,
          pendingCount: pendingCount,
          authenticatedOwnerId: authenticatedUser.id,
          message: 'Active student identity could not be verified. Please sign in again.',
        );
        _lastSyncResult = res;
        return res;
      }

      final savedOwnerId = await AppConfig.getSavedCloudOwnerId();
      if (savedOwnerId != null &&
          savedOwnerId.isNotEmpty &&
          savedOwnerId != authenticatedUser.id) {
        stopwatch.stop();
        final res = SyncResult(
          status: SyncStatus.failed,
          pendingCount: pendingCount,
          authenticatedOwnerId: authenticatedUser.id,
          message: 'Authenticated session does not match active student owner. Please sign in again.',
        );
        _lastSyncResult = res;
        return res;
      }

      final localStudents = await db.query(
        'students',
        where: 'id = ?',
        whereArgs: [activeStudentId],
        limit: 1,
      );
      _log('Synchronizing verified active student $activeStudentId (other local profiles isolated).');

      final Set<String> verifiedCloudStudentIds = {};
      final Map<String, Map<String, dynamic>> studentById = {
        for (final s in localStudents) (s['id'] as String): s,
      };
      bool abortedByAccountSwitch = false;

      // Pre-check whether any student_profile queue items are actually pending
      final pendingProfileQueueRows = await db.query(
        'sync_queue',
        columns: ['id', 'entity_id'],
        where: "entity_type = 'student_profile' AND status IN ('pending', 'failed') AND (entity_id = ? OR payload_json LIKE ?)",
        whereArgs: [activeStudentId, '%$activeStudentId%'],
      );
      final bool hasPendingProfileUpdate = pendingProfileQueueRows.isNotEmpty;

      for (var s in localStudents) {
        if (_supabaseClient!.auth.currentUser?.id != authenticatedUser.id ||
            await _resolveExplicitActiveStudentId(db) != activeStudentId) {
          abortedByAccountSwitch = true;
          break;
        }
        final studentId = s['id'] as String;
        final classroomCode = (s['classroom_code'] as String?)?.trim() ?? '';
        if (classroomCode.isEmpty) {
          _log('Student $studentId has no classroom_code; skipping cloud sync until classroom enrollment.');
          hasUnenrolledStudent = true;
          continue;
        }
        try {
          // Verify existing cloud profile ownership before any profile write.
          // Note: maybeSingle() returning null under RLS does NOT prove the profile
          // does not exist; it may exist under a different owner_id.
          final existingCloud = await _supabaseClient!
              .from('student_profiles')
              .select('id, owner_id')
              .eq('id', studentId)
              .maybeSingle();

          if (existingCloud != null) {
            final cloudOwnerId = existingCloud['owner_id'] as String?;
            if (cloudOwnerId != null && cloudOwnerId != authenticatedUser.id) {
              stopwatch.stop();
              final res = SyncResult(
                status: SyncStatus.failed,
                pendingCount: pendingCount,
                authenticatedOwnerId: authenticatedUser.id,
                message: 'Cloud profile ownership mismatch. Please sign in with your username and password. Local progress preserved.',
              );
              _lastSyncResult = res;
              return res;
            }

            // Profile exists in Supabase and ownership is verified.
            verifiedCloudStudentIds.add(studentId);
            if (!hasPendingProfileUpdate) {
              _log('Verified existing cloud profile $studentId (owner: ${authenticatedUser.id}); skipping unnecessary upsert.');
            } else {
              _log('Updating mutable profile fields for verified student $studentId...');
              final updatePayload = {
                'name': s['name'],
                'preferred_language': s['preferred_language'] ?? 'en',
                'avatar_id': s['avatar_id'] ?? 'avatar_owl',
                'last_active_at': s['last_active_at'] ?? DateTime.now().toIso8601String(),
              };
              jsonPayloadBytes += utf8.encode(json.encode(updatePayload)).length;
              await _supabaseClient!
                  .from('student_profiles')
                  .update(updatePayload)
                  .eq('id', studentId)
                  .eq('owner_id', authenticatedUser.id);
              await db.update(
                'sync_queue',
                {
                  'status': 'synced',
                  'last_attempt_at': DateTime.now().toIso8601String(),
                },
                where: "entity_type = 'student_profile' AND (entity_id = ? OR payload_json LIKE ?)",
                whereArgs: [studentId, '%$studentId%'],
              );
            }
          } else {
            // Profile was not visible via RLS SELECT: either it does not exist yet
            // or it exists under a different owner_id. Use INSERT (never UPSERT) so
            // existing ownership is never overwritten and conflicts are caught cleanly.
            _log('Profile $studentId not visible to current session; attempting safe insert...');
            final profilePayload = {
              'id': studentId,
              'owner_id': authenticatedUser.id,
              'name': s['name'],
              'class_id': s['class_id'],
              'preferred_language': s['preferred_language'] ?? 'en',
              'avatar_id': s['avatar_id'] ?? 'avatar_owl',
              'classroom_code': classroomCode,
              'created_at': s['created_at'],
              'last_active_at': s['last_active_at'] ?? DateTime.now().toIso8601String(),
            };
            jsonPayloadBytes += utf8.encode(json.encode(profilePayload)).length;
            await _supabaseClient!.from('student_profiles').insert(profilePayload);
            verifiedCloudStudentIds.add(studentId);
            _log('Student profile $studentId successfully created in cloud.');

            await db.update(
              'sync_queue',
              {
                'status': 'synced',
                'last_attempt_at': DateTime.now().toIso8601String(),
              },
              where: "entity_type = 'student_profile' AND (entity_id = ? OR payload_json LIKE ?)",
              whereArgs: [studentId, '%$studentId%'],
            );
          }
        } on PostgrestException catch (profileError) {
          _logError('student_profiles.sync ($studentId)', profileError);
          if (profileError.code == '23505' || profileError.code == '42501') {
            stopwatch.stop();
            final res = SyncResult(
              status: SyncStatus.failed,
              pendingCount: pendingCount,
              authenticatedOwnerId: authenticatedUser.id,
              message:
                  'This student profile is bound to a different cloud session. Please sign in with your username and password before syncing. Local progress preserved.',
            );
            _lastSyncResult = res;
            return res;
          }
          lastServerErrorMessage = _extractPostgrestErrorMessage(profileError);
        } catch (profileError) {
          _logError('student_profiles.sync ($studentId)', profileError);
          lastServerErrorMessage = _extractPostgrestErrorMessage(profileError);
        }
      }

      // =========================================================================
      // STEP 2: Query queue items for the active student only (preserve others)
      // =========================================================================
      final allQueueItems = await db.query(
        'sync_queue',
        where: "status = 'pending' OR status = 'failed'",
        orderBy: 'created_at ASC',
      );
      final queueItems = allQueueItems
          .where((r) => doesQueueRowBelongToStudent(r, activeStudentId))
          .take(100)
          .toList();

      debugPrint(
        '[SyncService] Queue contains ${queueItems.length} items for active student $activeStudentId '
        '(${allQueueItems.length} total pending across all local profiles).',
      );

      if (queueItems.isEmpty) {
        stopwatch.stop();
        final localOnly = await getLocalOnlySyncCount();
        final metrics = SyncMetrics(
          recordsAttempted: 0,
          recordsSynced: 0,
          recordsFailed: 0,
          jsonPayloadBytes: jsonPayloadBytes,
          syncDurationMs: stopwatch.elapsedMilliseconds,
          payloadTransferRateKbps: stopwatch.elapsedMilliseconds > 0
              ? (jsonPayloadBytes / 1024.0) / (stopwatch.elapsedMilliseconds / 1000.0)
              : 0.0,
          lastSyncedAt: DateTime.now(),
        );
        _lastMetrics = metrics;
        final res = SyncResult(
          status: hasUnenrolledStudent ? SyncStatus.enrollmentRequired : SyncStatus.synced,
          pendingCount: 0,
          localOnlyCount: localOnly,
          authenticatedOwnerId: authenticatedUser.id,
          metrics: metrics,
          message: hasUnenrolledStudent
              ? 'Classroom code required before syncing academic progress.'
              : 'All records are up to date.',
        );
        _lastSyncResult = res;
        return res;
      }

      // Strict Ordering:
      // Profiles are processed first, then attempts
      final profileItems = queueItems.where((r) => r['entity_type'] == 'student_profile').toList();
      final attemptItems = queueItems.where((r) => r['entity_type'] == 'attempt').toList();
      final otherItems = queueItems.where((r) => r['entity_type'] != 'student_profile' && r['entity_type'] != 'attempt').toList();

      // 1. Process profile items from queue
      for (var row in profileItems) {
        if (_supabaseClient!.auth.currentUser?.id != authenticatedUser.id ||
            await _resolveExplicitActiveStudentId(db) != activeStudentId) {
          abortedByAccountSwitch = true;
          _log('Sync aborted: authenticated account changed during profile sync.');
          break;
        }
        final itemId = row['id'] as String;
        final payloadJson = row['payload_json'] as String;
        final Map<String, dynamic> payload = json.decode(payloadJson);
        final studentId = payload['id'] as String;
        final classroomCode = (payload['classroom_code'] as String?)?.trim() ?? '';
        if (classroomCode.isEmpty) {
          hasUnenrolledStudent = true;
          continue;
        }
        recordsAttempted++;

        try {
          if (verifiedCloudStudentIds.contains(studentId)) {
            final updateMap = {
              'name': payload['name'],
              'preferred_language': payload['preferred_language'] ?? 'en',
              'avatar_id': payload['avatar_id'] ?? 'avatar_owl',
              'last_active_at': payload['last_active_at'] ?? DateTime.now().toIso8601String(),
            };
            jsonPayloadBytes += utf8.encode(json.encode(updateMap)).length;
            await _supabaseClient!
                .from('student_profiles')
                .update(updateMap)
                .eq('id', studentId)
                .eq('owner_id', authenticatedUser.id);
          } else {
            final profileMap = {
              'id': studentId,
              'owner_id': authenticatedUser.id,
              'name': payload['name'],
              'class_id': payload['class_id'],
              'preferred_language': payload['preferred_language'] ?? 'en',
              'avatar_id': payload['avatar_id'] ?? 'avatar_owl',
              'classroom_code': classroomCode,
              'created_at': payload['created_at'],
              'last_active_at': payload['last_active_at'],
            };
            jsonPayloadBytes += utf8.encode(json.encode(profileMap)).length;
            await _supabaseClient!.from('student_profiles').insert(profileMap);
            verifiedCloudStudentIds.add(studentId);
          }

          await db.update(
            'sync_queue',
            {
              'status': 'synced',
              'last_attempt_at': DateTime.now().toIso8601String(),
            },
            where: 'id = ?',
            whereArgs: [itemId],
          );
          syncedSuccess++;
          debugPrint('[SyncService] Synced profile queue item: $itemId (Student: $studentId)');
        } catch (e) {
          _logError('student_profiles.queue_upsert ($itemId)', e);
          lastServerErrorMessage = _extractPostgrestErrorMessage(e);
          recordsFailed++;
          final retries = (row['retry_count'] as int) + 1;
          await db.update(
            'sync_queue',
            {
              'status': 'failed',
              'retry_count': retries,
              'last_attempt_at': DateTime.now().toIso8601String(),
            },
            where: 'id = ?',
            whereArgs: [itemId],
          );
        }
      }

      // 2. Process attempt items with classroom gate, trusted class lookup & ignoreDuplicates: true
      for (var row in attemptItems) {
        if (_supabaseClient!.auth.currentUser?.id != authenticatedUser.id ||
            await _resolveExplicitActiveStudentId(db) != activeStudentId) {
          abortedByAccountSwitch = true;
          _log('Sync aborted: authenticated account changed during attempt sync.');
          break;
        }
        final itemId = row['id'] as String;
        final payloadJson = row['payload_json'] as String;
        final Map<String, dynamic> payload = json.decode(payloadJson);
        final studentId = payload['student_id'] as String?;

        final stuRecord = studentId != null ? studentById[studentId] : null;
        final stuClassroomCode = (stuRecord?['classroom_code'] as String?)?.trim() ?? '';
        if (stuRecord != null && stuClassroomCode.isEmpty) {
          _log('Deferring attempt $itemId: student $studentId has not joined a classroom.');
          hasUnenrolledStudent = true;
          continue;
        }
        recordsAttempted++;

        // Verify referenced student_id exists in Supabase before inserting
        if (studentId == null || !verifiedCloudStudentIds.contains(studentId)) {
          bool studentExistsInCloud = false;
          if (studentId != null) {
            try {
              final check = await _supabaseClient!
                  .from('student_profiles')
                  .select('id')
                  .eq('id', studentId)
                  .maybeSingle();
              if (check != null) {
                studentExistsInCloud = true;
                verifiedCloudStudentIds.add(studentId);
              }
            } catch (e) {
              _logError('student_profiles.check ($studentId)', e);
            }
          }

          if (!studentExistsInCloud) {
            debugPrint('[SyncService] Cannot sync attempt $itemId: student_id $studentId is not in Supabase.');
            lastServerErrorMessage = 'Student profile must exist in cloud before uploading quiz attempts.';
            recordsFailed++;
            final retries = (row['retry_count'] as int) + 1;
            await db.update(
              'sync_queue',
              {
                'status': 'failed',
                'retry_count': retries,
                'last_attempt_at': DateTime.now().toIso8601String(),
              },
              where: 'id = ?',
              whereArgs: [itemId],
            );
            continue;
          }
        }

        try {
          // Verify academic eligibility via trusted SQLite question->topic->subject mapping
          final qId = (payload['question_id'] as String?) ?? '';
          final contentClassId = await _resolveTrustedContentClassId(
            db,
            qId,
            payload['content_class_id'] as String?,
          );
          final primaryClassId = stuRecord?['class_id'] as String?;
          if (primaryClassId != null && contentClassId != null && contentClassId != primaryClassId) {
            _log('Skipping exploration attempt ${payload['attempt_id']} ($contentClassId != $primaryClassId); marking local_only.');
            await db.update(
              'sync_queue',
              {'status': 'local_only', 'last_attempt_at': DateTime.now().toIso8601String()},
              where: 'id = ?',
              whereArgs: [itemId],
            );
            continue;
          }

          final normalizedDiff = _normalizeDifficulty(payload['difficulty']);
          _log('Upserting attempt ${payload['attempt_id']} for student $studentId (class: $contentClassId, diff: $normalizedDiff)');

          final attemptMap = {
            'id': payload['attempt_id'],
            'student_id': payload['student_id'],
            'question_id': payload['question_id'],
            'topic_id': payload['topic_id'],
            'skill_id': payload['skill_id'],
            'selected_option_id': payload['selected_option_id'],
            'is_correct': payload['is_correct'],
            'difficulty': normalizedDiff,
            'mastery_before': payload['mastery_before'],
            'mastery_after': payload['mastery_after'],
            'content_class_id': contentClassId,
            'answered_at': payload['answered_at'],
            'created_at': payload['created_at'],
          };
          jsonPayloadBytes += utf8.encode(json.encode(attemptMap)).length;

          await _supabaseClient!.from('student_attempts').upsert(
            attemptMap,
            ignoreDuplicates: true,
          );

          await db.update(
            'sync_queue',
            {
              'status': 'synced',
              'last_attempt_at': DateTime.now().toIso8601String(),
            },
            where: 'id = ?',
            whereArgs: [itemId],
          );
          syncedSuccess++;
          _log('Attempt ${payload['attempt_id']} successfully synced.');
        } catch (e) {
          _logError('student_attempts.upsert ($itemId)', e);
          lastServerErrorMessage = _extractPostgrestErrorMessage(e);
          recordsFailed++;
          final retries = (row['retry_count'] as int) + 1;
          await db.update(
            'sync_queue',
            {
              'status': 'failed',
              'retry_count': retries,
              'last_attempt_at': DateTime.now().toIso8601String(),
            },
            where: 'id = ?',
            whereArgs: [itemId],
          );
        }
      }

      // 3. Sync any other remaining items
      for (var row in otherItems) {
        if (abortedByAccountSwitch ||
            _supabaseClient!.auth.currentUser?.id != authenticatedUser.id ||
            await _resolveExplicitActiveStudentId(db) != activeStudentId) {
          abortedByAccountSwitch = true;
          break;
        }
        final itemId = row['id'] as String;
        await db.update(
          'sync_queue',
          {
            'status': 'synced',
            'last_attempt_at': DateTime.now().toIso8601String(),
          },
          where: 'id = ?',
          whereArgs: [itemId],
        );
        syncedSuccess++;
      }

      stopwatch.stop();
      final durationMs = stopwatch.elapsedMilliseconds;
      final transferRateKbps = durationMs > 0
          ? (jsonPayloadBytes / 1024.0) / (durationMs / 1000.0)
          : 0.0;
      final metrics = SyncMetrics(
        recordsAttempted: recordsAttempted,
        recordsSynced: syncedSuccess,
        recordsFailed: recordsFailed,
        jsonPayloadBytes: jsonPayloadBytes,
        syncDurationMs: durationMs,
        payloadTransferRateKbps: transferRateKbps,
        lastSyncedAt: DateTime.now(),
      );
      _lastMetrics = metrics;

      final remaining = await getPendingSyncCount();
      final localOnly = await getLocalOnlySyncCount();
      if (abortedByAccountSwitch) {
        final res = SyncResult(
          status: syncedSuccess > 0 ? SyncStatus.partial : SyncStatus.failed,
          pendingCount: remaining,
          syncedCount: syncedSuccess,
          localOnlyCount: localOnly,
          authenticatedOwnerId: authenticatedUser.id,
          metrics: metrics,
          message: 'Synchronization stopped because the active account changed. Local data safe.',
        );
        _lastSyncResult = res;
        return res;
      } else if (remaining == 0) {
        final res = SyncResult(
          status: hasUnenrolledStudent ? SyncStatus.enrollmentRequired : SyncStatus.synced,
          pendingCount: 0,
          syncedCount: syncedSuccess,
          localOnlyCount: localOnly,
          authenticatedOwnerId: authenticatedUser.id,
          metrics: metrics,
          message: hasUnenrolledStudent
              ? 'Classroom code required before syncing academic progress.'
              : (syncedSuccess > 0
                  ? 'Successfully synchronized $syncedSuccess records.'
                  : 'All records are up to date.'),
        );
        _lastSyncResult = res;
        return res;
      } else if (hasUnenrolledStudent && syncedSuccess == 0 && recordsFailed == 0) {
        final res = SyncResult(
          status: SyncStatus.enrollmentRequired,
          pendingCount: remaining,
          syncedCount: 0,
          localOnlyCount: localOnly,
          authenticatedOwnerId: authenticatedUser.id,
          metrics: metrics,
          message: 'Classroom code required to sync $remaining academic records. Local data safe.',
        );
        _lastSyncResult = res;
        return res;
      } else {
        final String failMessage;
        if (syncedSuccess > 0) {
          failMessage = 'Synced $syncedSuccess records, $remaining remaining. (Server: ${lastServerErrorMessage ?? "in progress"})';
        } else if (lastServerErrorMessage != null) {
          failMessage = 'Cloud rejected sync: $lastServerErrorMessage. Local data safe.';
        } else {
          failMessage = 'Could not sync $remaining records. Progress is safely saved locally.';
        }

        final res = SyncResult(
          status: syncedSuccess > 0 ? SyncStatus.partial : SyncStatus.failed,
          pendingCount: remaining,
          syncedCount: syncedSuccess,
          localOnlyCount: localOnly,
          authenticatedOwnerId: authenticatedUser.id,
          metrics: metrics,
          message: failMessage,
        );
        _lastSyncResult = res;
        return res;
      }
    } catch (unexpectedError) {
      _logError('sync.unexpected', unexpectedError);
      final res = SyncResult(
        status: SyncStatus.failed,
        pendingCount: await getPendingSyncCount(),
        message: _toUserFriendlyError(unexpectedError),
      );
      _lastSyncResult = res;
      return res;
    } finally {
      _isSynchronizing = false;
    }
  }
}
