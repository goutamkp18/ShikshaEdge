import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:shiksha_edge/models/classroom.dart';
import 'package:shiksha_edge/models/qr_transfer.dart';
import 'package:shiksha_edge/models/school_info.dart';
import 'package:shiksha_edge/models/student_profile.dart';
import 'package:shiksha_edge/models/student_progress.dart';
import 'package:shiksha_edge/models/sync_operation.dart';
import 'package:shiksha_edge/models/teacher_profile.dart';
import 'package:sqflite/sqflite.dart';

/// Persistent SQLite database for offline-first ShikshaEdge storage.
class LocalDatabase {
  LocalDatabase._({DatabaseFactory? factory, String? customPath})
      : _factory = factory,
        _customPath = customPath;

  static final LocalDatabase instance = LocalDatabase._();

  /// Constructor for isolated unit tests (e.g. `inMemoryDatabasePath` + `databaseFactoryFfi`).
  factory LocalDatabase.forTesting({
    required DatabaseFactory factory,
    String? path,
  }) {
    return LocalDatabase._(
      factory: factory,
      customPath: path ?? inMemoryDatabasePath,
    );
  }

  final DatabaseFactory? _factory;
  final String? _customPath;
  Database? _db;

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    _db = await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final factory = _factory ?? databaseFactory;
    final String dbPath;
    if (_customPath != null) {
      dbPath = _customPath;
    } else {
      final dir = await getDatabasesPath();
      dbPath = p.join(dir, 'shiksha_edge_offline_v1.db');
    }

    return factory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 1,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: _onCreate,
      ),
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE cached_profiles (
        id TEXT PRIMARY KEY,
        full_name TEXT NOT NULL,
        email TEXT NOT NULL,
        school_name TEXT NOT NULL,
        school_location TEXT,
        contact_number TEXT,
        district TEXT,
        state TEXT,
        school_type TEXT,
        grades_taught TEXT,
        school_id TEXT,
        role TEXT NOT NULL,
        is_approved INTEGER NOT NULL DEFAULT 0,
        approval_status TEXT NOT NULL,
        approved_by TEXT,
        approved_at TEXT,
        rejected_at TEXT,
        rejection_reason TEXT,
        version INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE schools (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        location TEXT,
        district TEXT,
        state TEXT,
        school_type TEXT,
        contact_number TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE classrooms (
        id TEXT PRIMARY KEY,
        teacher_id TEXT NOT NULL,
        name TEXT NOT NULL,
        grade INTEGER NOT NULL CHECK(grade >= 3 AND grade <= 8),
        section TEXT,
        academic_year TEXT NOT NULL,
        description TEXT,
        classroom_code TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'active',
        archived_at TEXT,
        deleted_at TEXT,
        version INTEGER NOT NULL DEFAULT 1,
        sync_status TEXT NOT NULL DEFAULT 'synced',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_local_classrooms_teacher ON classrooms(teacher_id)',
    );

    await db.execute('''
      CREATE TABLE students (
        id TEXT PRIMARY KEY,
        full_name TEXT NOT NULL,
        grade INTEGER CHECK(grade IS NULL OR (grade >= 3 AND grade <= 8)),
        student_code TEXT,
        school_id TEXT,
        created_by_teacher_id TEXT,
        overall_mastery REAL,
        version INTEGER NOT NULL DEFAULT 1,
        sync_status TEXT NOT NULL DEFAULT 'synced',
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE classroom_students (
        id TEXT PRIMARY KEY,
        classroom_id TEXT NOT NULL,
        student_id TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'active',
        enrolled_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        version INTEGER NOT NULL DEFAULT 1,
        sync_status TEXT NOT NULL DEFAULT 'synced',
        UNIQUE(classroom_id, student_id)
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_local_cs_classroom ON classroom_students(classroom_id)',
    );
    await db.execute(
      'CREATE INDEX idx_local_cs_student ON classroom_students(student_id)',
    );

    await db.execute('''
      CREATE TABLE topic_mastery (
        id TEXT PRIMARY KEY,
        student_id TEXT NOT NULL,
        classroom_id TEXT,
        topic TEXT NOT NULL,
        mastery_probability REAL NOT NULL,
        attempt_count INTEGER NOT NULL DEFAULT 0,
        correct_count INTEGER NOT NULL DEFAULT 0,
        last_attempt_at TEXT,
        updated_at TEXT NOT NULL,
        UNIQUE(student_id, topic)
      )
    ''');

    await db.execute('''
      CREATE TABLE student_attempts (
        id TEXT PRIMARY KEY,
        classroom_id TEXT,
        student_id TEXT NOT NULL,
        topic TEXT,
        score REAL,
        is_correct INTEGER,
        attempted_at TEXT NOT NULL,
        synced_at TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE qr_transfers (
        id TEXT PRIMARY KEY,
        teacher_id TEXT NOT NULL,
        classroom_id TEXT,
        student_id TEXT,
        student_name TEXT NOT NULL,
        student_code TEXT,
        grade INTEGER,
        bkt_mastery_score REAL,
        topics_json TEXT NOT NULL,
        payload_json TEXT NOT NULL,
        checksum TEXT,
        scanned_at TEXT NOT NULL,
        synced_at TEXT,
        sync_status TEXT NOT NULL DEFAULT 'pending_create'
      )
    ''');

    await db.execute('''
      CREATE TABLE sync_queue (
        id TEXT PRIMARY KEY,
        entity_type TEXT NOT NULL,
        record_id TEXT NOT NULL,
        operation_type TEXT NOT NULL,
        payload_json TEXT NOT NULL,
        user_id TEXT NOT NULL,
        retry_count INTEGER NOT NULL DEFAULT 0,
        status TEXT NOT NULL DEFAULT 'pending',
        error_details TEXT,
        conflict_server_json TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX idx_local_sync_queue_status ON sync_queue(status, created_at)',
    );
  }

  Future<void> close() async {
    final db = _db;
    if (db != null && db.isOpen) {
      await db.close();
      _db = null;
    }
  }

  // ---------------------------------------------------------------------------
  // Profiles & Schools
  // ---------------------------------------------------------------------------

  Future<void> upsertProfile(TeacherProfile profile) async {
    final db = await database;
    await db.insert(
      'cached_profiles',
      profile.toSqlite(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> upsertProfiles(List<TeacherProfile> profiles) async {
    final db = await database;
    final batch = db.batch();
    for (final profile in profiles) {
      batch.insert(
        'cached_profiles',
        profile.toSqlite(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<TeacherProfile?> getProfileById(String id) async {
    final db = await database;
    final rows = await db.query(
      'cached_profiles',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return TeacherProfile.fromJson(rows.first);
  }

  Future<List<TeacherProfile>> getAllTeacherProfiles() async {
    final db = await database;
    final rows = await db.query(
      'cached_profiles',
      where: "role != 'admin'",
      orderBy: 'created_at DESC',
    );
    return rows.map(TeacherProfile.fromJson).toList();
  }

  Future<void> upsertSchools(List<SchoolInfo> schools) async {
    final db = await database;
    final batch = db.batch();
    for (final school in schools) {
      batch.insert(
        'schools',
        school.toSqlite(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<List<SchoolInfo>> getSchools() async {
    final db = await database;
    final rows = await db.query('schools', orderBy: 'name ASC');
    return rows.map(SchoolInfo.fromJson).toList();
  }

  // ---------------------------------------------------------------------------
  // Classrooms
  // ---------------------------------------------------------------------------

  Future<List<Classroom>> getClassroomsForTeacher(
    String teacherId, {
    bool includePendingDelete = false,
  }) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT c.*,
        (
          SELECT COUNT(*)
          FROM classroom_students cs
          WHERE cs.classroom_id = c.id AND cs.status = 'active'
        ) AS student_count
      FROM classrooms c
      WHERE c.teacher_id = ?
        ${includePendingDelete ? '' : "AND c.sync_status != 'pending_delete' AND c.deleted_at IS NULL"}
      ORDER BY c.grade ASC, c.name ASC
    ''', [teacherId]);
    return rows.map(Classroom.fromJson).toList();
  }

  Future<Classroom?> getClassroomById(String id) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT c.*,
        (
          SELECT COUNT(*)
          FROM classroom_students cs
          WHERE cs.classroom_id = c.id AND cs.status = 'active'
        ) AS student_count
      FROM classrooms c
      WHERE c.id = ?
      LIMIT 1
    ''', [id]);
    if (rows.isEmpty) return null;
    return Classroom.fromJson(rows.first);
  }

  Future<void> upsertClassroom(Classroom classroom) async {
    final db = await database;
    await db.insert(
      'classrooms',
      classroom.toSqlite(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteClassroomHard(String id) async {
    final db = await database;
    await db.delete('classroom_students', where: 'classroom_id = ?', whereArgs: [id]);
    await db.delete('classrooms', where: 'id = ?', whereArgs: [id]);
  }

  /// Replaces synced classrooms with server state while preserving any local
  /// records that still have pending offline changes.
  Future<void> mergeRemoteClassrooms(
    String teacherId,
    List<Classroom> remoteList,
  ) async {
    final db = await database;
    final localRows = await db.query(
      'classrooms',
      where: 'teacher_id = ?',
      whereArgs: [teacherId],
    );
    final pendingIds = localRows
        .where((r) => (r['sync_status'] as String?) != RecordSyncStatus.synced.value)
        .map((r) => r['id'] as String)
        .toSet();

    final remoteIds = remoteList.map((c) => c.id).toSet();
    final batch = db.batch();

    for (final row in localRows) {
      final id = row['id'] as String;
      if (!pendingIds.contains(id) && !remoteIds.contains(id)) {
        batch.delete('classrooms', where: 'id = ?', whereArgs: [id]);
      }
    }

    for (final remote in remoteList) {
      if (!pendingIds.contains(remote.id)) {
        batch.insert(
          'classrooms',
          remote.copyWith(syncStatus: RecordSyncStatus.synced).toSqlite(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    }

    await batch.commit(noResult: true);
  }

  // ---------------------------------------------------------------------------
  // Students, Enrollments, BKT Topic Mastery
  // ---------------------------------------------------------------------------

  Future<List<StudentProfile>> getStudentsForTeacher(
    String teacherId, {
    String? classroomId,
  }) async {
    final db = await database;
    final whereClause = classroomId != null
        ? 'AND cs.classroom_id = ?'
        : '';
    final args = <Object?>[
      teacherId,
      teacherId,
      if (classroomId != null) classroomId,
    ];

    final rows = await db.rawQuery('''
      SELECT DISTINCT s.*,
        cs.classroom_id AS classroom_id,
        c.name AS classroom_name
      FROM students s
      LEFT JOIN classroom_students cs
        ON cs.student_id = s.id AND cs.status = 'active'
      LEFT JOIN classrooms c
        ON c.id = cs.classroom_id AND c.teacher_id = ?
      WHERE (
        s.created_by_teacher_id = ?
        OR c.id IS NOT NULL
      )
      $whereClause
      ORDER BY s.full_name ASC
    ''', args);
    return rows.map(StudentProfile.fromJson).toList();
  }

  Future<void> upsertStudent(StudentProfile student) async {
    final db = await database;
    await db.insert(
      'students',
      student.toSqlite(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> upsertEnrollment({
    required String id,
    required String classroomId,
    required String studentId,
    required String status,
    required RecordSyncStatus syncStatus,
  }) async {
    final db = await database;
    final now = DateTime.now().toUtc().toIso8601String();
    await db.insert(
      'classroom_students',
      {
        'id': id,
        'classroom_id': classroomId,
        'student_id': studentId,
        'status': status,
        'enrolled_at': now,
        'updated_at': now,
        'version': 1,
        'sync_status': syncStatus.value,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<TopicMastery>> getTopicMasteryForStudent(String studentId) async {
    final db = await database;
    final rows = await db.query(
      'topic_mastery',
      where: 'student_id = ?',
      whereArgs: [studentId],
      orderBy: 'mastery_probability ASC',
    );
    return rows.map(TopicMastery.fromJson).toList();
  }

  Future<void> upsertTopicMasteries({
    required String studentId,
    String? classroomId,
    required List<TopicMastery> topics,
  }) async {
    final db = await database;
    final now = DateTime.now().toUtc().toIso8601String();
    final batch = db.batch();
    for (final topic in topics) {
      batch.insert(
        'topic_mastery',
        {
          'id': '${studentId}_${topic.topic.toLowerCase()}',
          'student_id': studentId,
          'classroom_id': classroomId,
          'topic': topic.topic,
          'mastery_probability': topic.masteryProbability,
          'attempt_count': topic.attemptCount,
          'correct_count': topic.correctCount,
          'last_attempt_at': topic.lastAttemptAt?.toIso8601String(),
          'updated_at': now,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  // ---------------------------------------------------------------------------
  // QR Progress Transfers
  // ---------------------------------------------------------------------------

  Future<List<QrProgressTransfer>> getQrTransfersForTeacher(
    String teacherId,
  ) async {
    final db = await database;
    final rows = await db.query(
      'qr_transfers',
      where: 'teacher_id = ?',
      whereArgs: [teacherId],
      orderBy: 'scanned_at DESC',
    );
    return rows.map(QrProgressTransfer.fromJson).toList();
  }

  Future<void> upsertQrTransfer(QrProgressTransfer transfer) async {
    final db = await database;
    await db.insert(
      'qr_transfers',
      transfer.toSqlite(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ---------------------------------------------------------------------------
  // Sync Queue
  // ---------------------------------------------------------------------------

  Future<void> enqueueSyncOperation(SyncOperation op) async {
    final db = await database;
    // Deduplicate pending create/update for same entity+record so repeated offline edits
    // collapse into one clean operation.
    final existing = await db.query(
      'sync_queue',
      where:
          "entity_type = ? AND record_id = ? AND status IN ('pending', 'failed')",
      whereArgs: [op.entityType.value, op.recordId],
      limit: 1,
    );

    if (existing.isNotEmpty) {
      final prev = SyncOperation.fromSqlite(existing.first);
      if (prev.operationType == SyncOperationType.create &&
          op.operationType == SyncOperationType.delete) {
        // Created offline and deleted offline before ever reaching server: remove from queue.
        await db.delete('sync_queue', where: 'id = ?', whereArgs: [prev.id]);
        return;
      }

      final mergedType = prev.operationType == SyncOperationType.create &&
              op.operationType == SyncOperationType.update
          ? SyncOperationType.create
          : op.operationType;

      await db.update(
        'sync_queue',
        {
          'operation_type': mergedType.value,
          'payload_json': op.payloadJson,
          'retry_count': 0,
          'status': QueueItemStatus.pending.value,
          'error_details': null,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [prev.id],
      );
      return;
    }

    await db.insert(
      'sync_queue',
      op.toSqlite(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<SyncOperation>> getPendingSyncOperations(String userId) async {
    final db = await database;
    final rows = await db.query(
      'sync_queue',
      where:
          "user_id = ? AND status IN ('pending', 'failed', 'in_progress')",
      whereArgs: [userId],
      orderBy: 'created_at ASC',
    );
    return rows.map(SyncOperation.fromSqlite).toList();
  }

  Future<List<SyncOperation>> getAllSyncOperations(String userId) async {
    final db = await database;
    final rows = await db.query(
      'sync_queue',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'updated_at DESC',
    );
    return rows.map(SyncOperation.fromSqlite).toList();
  }

  Future<int> getPendingCount(String userId) async {
    final db = await database;
    final result = await db.rawQuery(
      "SELECT COUNT(*) AS cnt FROM sync_queue WHERE user_id = ? AND status IN ('pending', 'failed', 'in_progress', 'conflict')",
      [userId],
    );
    return (result.first['cnt'] as num?)?.toInt() ?? 0;
  }

  Future<void> updateSyncOperationStatus({
    required String id,
    required QueueItemStatus status,
    int? retryCount,
    String? errorDetails,
    String? conflictServerJson,
  }) async {
    final db = await database;
    await db.update(
      'sync_queue',
      {
        'status': status.value,
        if (retryCount != null) 'retry_count': retryCount,
        'error_details': errorDetails,
        if (conflictServerJson != null)
          'conflict_server_json': conflictServerJson,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteSyncOperation(String id) async {
    final db = await database;
    await db.delete('sync_queue', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> clearUserSyncData(String userId) async {
    final db = await database;
    await db.delete('sync_queue', where: 'user_id = ?', whereArgs: [userId]);
  }

  /// Helper to compute dashboard summary counts strictly from local SQLite records.
  Future<Map<String, int>> getTeacherDashboardCounts(String teacherId) async {
    final classrooms = await getClassroomsForTeacher(teacherId);
    final students = await getStudentsForTeacher(teacherId);
    final pendingCount = await getPendingCount(teacherId);
    final transfers = await getQrTransfersForTeacher(teacherId);

    var remediation = 0;
    var onTrack = 0;
    var peerMentors = 0;
    for (final s in students) {
      switch (s.bktCategory) {
        case BktCategory.remediation:
          remediation++;
        case BktCategory.onTrack:
          onTrack++;
        case BktCategory.peerMentor:
          peerMentors++;
        case BktCategory.noData:
          break;
      }
    }

    return {
      'classrooms': classrooms.length,
      'students': students.length,
      'remediation': remediation,
      'onTrack': onTrack,
      'peerMentors': peerMentors,
      'pendingSync': pendingCount,
      'qrTransfers': transfers.length,
    };
  }

  /// Serializes any JSON-encodable map cleanly.
  static String encodeJson(Map<String, dynamic> data) => jsonEncode(data);
}
