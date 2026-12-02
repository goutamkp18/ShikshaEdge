import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:shiksha_edge/models/classroom.dart';
import 'package:shiksha_edge/models/classroom_join_request.dart';
import 'package:shiksha_edge/models/qr_sync_payload.dart';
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
        version: 4,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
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
        school_id TEXT,
        school_name TEXT,
        teacher_name TEXT,
        name TEXT NOT NULL,
        grade INTEGER NOT NULL CHECK(grade >= 3 AND grade <= 8),
        subject TEXT,
        section TEXT,
        academic_year TEXT NOT NULL,
        description TEXT,
        classroom_code TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'active',
        is_active INTEGER NOT NULL DEFAULT 1,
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
        class_id TEXT,
        student_code TEXT,
        phone_number TEXT,
        school_name TEXT,
        school_id TEXT,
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

    await _createJoinRequestsTable(db);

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
      CREATE TABLE IF NOT EXISTS student_attempts (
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

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _addColumnIfMissing(db, 'classrooms', 'school_id TEXT');
      await _addColumnIfMissing(db, 'classrooms', 'school_name TEXT');
      await _addColumnIfMissing(db, 'classrooms', 'teacher_name TEXT');
      await _addColumnIfMissing(db, 'classrooms', 'subject TEXT');
      await _addColumnIfMissing(
        db,
        'classrooms',
        'is_active INTEGER NOT NULL DEFAULT 1',
      );
      await _addColumnIfMissing(db, 'students', 'class_id TEXT');
      await _addColumnIfMissing(db, 'students', 'phone_number TEXT');
      await _addColumnIfMissing(db, 'students', 'school_name TEXT');
      await _createJoinRequestsTable(db);
    }
    if (oldVersion < 3) {
      await _createQrSyncTables(db);
    }
    if (oldVersion < 4) {
      await _addAnalyticsColumns(db);
    }
  }

  Future<void> _addAnalyticsColumns(Database db) async {
    await _addColumnIfMissing(db, 'students', 'username TEXT');
    await _addColumnIfMissing(db, 'students', 'last_active_at TEXT');
    await _addColumnIfMissing(db, 'student_attempts', 'answered_at TEXT');
  }

  Future<void> _addColumnIfMissing(
    Database db,
    String table,
    String columnDef,
  ) async {
    try {
      await db.execute('ALTER TABLE $table ADD COLUMN $columnDef');
    } catch (_) {}
  }

  Future<void> _createJoinRequestsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS classroom_join_requests (
        request_id TEXT PRIMARY KEY,
        teacher_id TEXT NOT NULL,
        student_id TEXT NOT NULL,
        student_name TEXT NOT NULL,
        student_identifier TEXT,
        student_grade INTEGER,
        class_id TEXT,
        student_school_name TEXT,
        student_school_id TEXT,
        district TEXT,
        state TEXT,
        classroom_id TEXT NOT NULL,
        classroom_name TEXT NOT NULL,
        classroom_section TEXT,
        classroom_code TEXT,
        status TEXT NOT NULL DEFAULT 'pending',
        requested_at TEXT NOT NULL,
        reviewed_at TEXT,
        rejection_reason TEXT,
        pending_operation_id TEXT,
        sync_status TEXT NOT NULL DEFAULT 'synced'
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_local_jr_teacher_status ON classroom_join_requests(teacher_id, status)',
    );
    await _createQrSyncTables(db);
  }

  Future<void> _createQrSyncTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS qr_sync_history (
        id TEXT PRIMARY KEY,
        sync_id TEXT NOT NULL,
        teacher_id TEXT NOT NULL,
        direction TEXT NOT NULL,
        counterparty_id TEXT NOT NULL,
        counterparty_name TEXT NOT NULL,
        classroom_id TEXT,
        data_type TEXT NOT NULL,
        learning_records_count INTEGER NOT NULL DEFAULT 0,
        assessment_records_count INTEGER NOT NULL DEFAULT 0,
        duplicate_skipped_count INTEGER NOT NULL DEFAULT 0,
        invalid_count INTEGER NOT NULL DEFAULT 0,
        status TEXT NOT NULL,
        error_details TEXT,
        created_at TEXT NOT NULL,
        synced_at TEXT
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_qr_history_teacher ON qr_sync_history(teacher_id, created_at DESC)',
    );

    await db.execute('''
      CREATE TABLE IF NOT EXISTS qr_imported_operations (
        operation_id TEXT PRIMARY KEY,
        sync_id TEXT NOT NULL,
        teacher_id TEXT NOT NULL,
        student_id TEXT NOT NULL,
        classroom_id TEXT,
        record_type TEXT NOT NULL,
        record_id TEXT NOT NULL,
        payload_json TEXT NOT NULL,
        status TEXT NOT NULL,
        imported_at TEXT NOT NULL,
        synced_at TEXT,
        error_details TEXT
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_qr_ops_teacher_status ON qr_imported_operations(teacher_id, status)',
    );

    await db.execute('''
      CREATE TABLE IF NOT EXISTS student_attempts (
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
    await _addColumnIfMissing(db, 'student_attempts', 'question_id TEXT');
    await _addColumnIfMissing(db, 'student_attempts', 'topic_id TEXT');
    await _addColumnIfMissing(db, 'student_attempts', 'skill_id TEXT');
    await _addColumnIfMissing(db, 'student_attempts', 'selected_option_id TEXT');
    await _addColumnIfMissing(db, 'student_attempts', 'difficulty TEXT');
    await _addColumnIfMissing(db, 'student_attempts', 'mastery_before REAL');
    await _addColumnIfMissing(db, 'student_attempts', 'mastery_after REAL');
    await _addColumnIfMissing(db, 'student_attempts', 'created_at TEXT');
    await _addColumnIfMissing(db, 'student_attempts', 'content_class_id TEXT');
    await _addColumnIfMissing(db, 'student_attempts', 'operation_id TEXT');
    await _addColumnIfMissing(db, 'student_attempts', 'source TEXT');
    await _addAnalyticsColumns(db);
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_student_attempts_student ON student_attempts(student_id, attempted_at DESC)',
    );

    await db.execute('''
      CREATE TABLE IF NOT EXISTS lesson_progress (
        id TEXT PRIMARY KEY,
        student_id TEXT NOT NULL,
        classroom_id TEXT,
        lesson_id TEXT NOT NULL,
        is_completed INTEGER NOT NULL DEFAULT 0,
        last_slide_index INTEGER NOT NULL DEFAULT 0,
        completed_at TEXT,
        updated_at TEXT NOT NULL,
        operation_id TEXT,
        UNIQUE(student_id, lesson_id)
      )
    ''');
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

  Future<void> deleteProfileById(String id) async {
    final db = await database;
    await db.delete('cached_profiles', where: 'id = ?', whereArgs: [id]);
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
        ) AS student_count,
        (
          SELECT COUNT(*)
          FROM classroom_join_requests jr
          WHERE jr.classroom_id = c.id AND jr.status = 'pending'
        ) AS pending_request_count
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
        ) AS student_count,
        (
          SELECT COUNT(*)
          FROM classroom_join_requests jr
          WHERE jr.classroom_id = c.id AND jr.status = 'pending'
        ) AS pending_request_count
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
    await db.delete('classroom_join_requests', where: 'classroom_id = ?', whereArgs: [id]);
    await db.delete('classrooms', where: 'id = ?', whereArgs: [id]);
  }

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
  // Approved Students & Memberships (populated ONLY via approved join requests)
  // ---------------------------------------------------------------------------

  Future<List<StudentProfile>> getApprovedStudentsForTeacher(
    String teacherId, {
    String? classroomId,
  }) async {
    final db = await database;
    final whereClause =
        classroomId != null ? 'AND cs.classroom_id = ?' : '';
    final args = <Object?>[
      teacherId,
      if (classroomId != null) classroomId,
    ];

    final rows = await db.rawQuery('''
      SELECT DISTINCT s.*,
        cs.classroom_id AS classroom_id,
        c.name AS classroom_name
      FROM students s
      INNER JOIN classroom_students cs
        ON cs.student_id = s.id AND cs.status = 'active'
      INNER JOIN classrooms c
        ON c.id = cs.classroom_id AND c.teacher_id = ?
      WHERE 1 = 1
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

  Future<void> replaceRemoteEnrollmentsForClassrooms(
    List<String> classroomIds,
    List<Map<String, dynamic>> remoteEnrollments,
  ) async {
    if (classroomIds.isEmpty) return;
    final db = await database;
    final placeholders = List.filled(classroomIds.length, '?').join(',');
    await db.delete(
      'classroom_students',
      where: "classroom_id IN ($placeholders) AND sync_status = 'synced'",
      whereArgs: classroomIds,
    );

    final batch = db.batch();
    final now = DateTime.now().toUtc().toIso8601String();
    for (final e in remoteEnrollments) {
      batch.insert(
        'classroom_students',
        {
          'id': (e['id'] ?? '${e['classroom_id']}_${e['student_id']}').toString(),
          'classroom_id': e['classroom_id'].toString(),
          'student_id': e['student_id'].toString(),
          'status': (e['status'] as String?) ?? 'active',
          'enrolled_at': (e['enrolled_at'] as String?) ?? now,
          'updated_at': (e['updated_at'] as String?) ?? now,
          'version': (e['version'] as num?)?.toInt() ?? 1,
          'sync_status': RecordSyncStatus.synced.value,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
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

  // ---------------------------------------------------------------------------
  // Classroom Join Requests
  // ---------------------------------------------------------------------------

  Future<List<ClassroomJoinRequest>> getJoinRequestsForTeacher(
    String teacherId, {
    String? status,
    String? classroomId,
  }) async {
    final db = await database;
    final whereParts = <String>['teacher_id = ?'];
    final args = <Object?>[teacherId];

    if (status != null) {
      whereParts.add('status = ?');
      args.add(status);
    }
    if (classroomId != null) {
      whereParts.add('classroom_id = ?');
      args.add(classroomId);
    }

    final rows = await db.query(
      'classroom_join_requests',
      where: whereParts.join(' AND '),
      whereArgs: args,
      orderBy: 'requested_at DESC',
    );
    return rows.map(ClassroomJoinRequest.fromJson).toList();
  }

  Future<void> upsertJoinRequest(
    String teacherId,
    ClassroomJoinRequest req,
  ) async {
    final db = await database;
    await db.insert(
      'classroom_join_requests',
      req.toSqlite(teacherId),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> mergeRemoteJoinRequests(
    String teacherId,
    List<ClassroomJoinRequest> remoteList,
  ) async {
    final db = await database;
    final localRows = await db.query(
      'classroom_join_requests',
      where: 'teacher_id = ?',
      whereArgs: [teacherId],
    );
    final pendingIds = localRows
        .where((r) => (r['sync_status'] as String?) != RecordSyncStatus.synced.value)
        .map((r) => r['request_id'] as String)
        .toSet();

    final remoteIds = remoteList.map((r) => r.requestId).toSet();
    final batch = db.batch();

    for (final row in localRows) {
      final id = row['request_id'] as String;
      if (!pendingIds.contains(id) && !remoteIds.contains(id)) {
        batch.delete(
          'classroom_join_requests',
          where: 'request_id = ?',
          whereArgs: [id],
        );
      }
    }

    for (final remote in remoteList) {
      if (!pendingIds.contains(remote.requestId)) {
        batch.insert(
          'classroom_join_requests',
          remote.copyWith(syncStatus: RecordSyncStatus.synced).toSqlite(teacherId),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    }

    await batch.commit(noResult: true);
  }

  // ---------------------------------------------------------------------------
  // Sync Queue
  // ---------------------------------------------------------------------------

  Future<void> enqueueSyncOperation(SyncOperation op) async {
    final db = await database;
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

  Future<Map<String, int>> getTeacherDashboardCounts(String teacherId) async {
    final classrooms = await getClassroomsForTeacher(teacherId);
    final students = await getApprovedStudentsForTeacher(teacherId);
    final pendingRequests = await getJoinRequestsForTeacher(
      teacherId,
      status: 'pending',
    );
    final pendingSync = await getPendingCount(teacherId);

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
      'pendingRequests': pendingRequests.length,
      'remediation': remediation,
      'onTrack': onTrack,
      'peerMentors': peerMentors,
      'pendingSync': pendingSync,
    };
  }

  Future<StudentProfile?> getStudentById(String id) async {
    final db = await database;
    final rows = await db.query(
      'students',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return StudentProfile.fromJson(rows.first);
  }

  Future<void> upsertTopicMasteries({
    required String studentId,
    String? classroomId,
    required List<TopicMastery> topics,
  }) async {
    final db = await database;
    final batch = db.batch();
    for (final t in topics) {
      batch.insert(
        'topic_mastery',
        {
          'id': '${studentId}_${t.topic}',
          'student_id': studentId,
          'classroom_id': classroomId,
          'topic': t.topic,
          'mastery_probability': t.masteryProbability,
          'attempt_count': t.attemptCount,
          'correct_count': t.correctCount,
          'last_attempt_at': t.lastAttemptAt?.toIso8601String(),
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  // ---------------------------------------------------------------------------
  // Offline QR Synchronization Storage
  // ---------------------------------------------------------------------------

  Future<bool> hasQrOperationBeenImported(String operationId) async {
    final db = await database;
    final rows = await db.query(
      'qr_imported_operations',
      columns: ['operation_id'],
      where: 'operation_id = ?',
      whereArgs: [operationId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<void> insertQrImportedOperation({
    required String operationId,
    required String syncId,
    required String teacherId,
    required String studentId,
    String? classroomId,
    required String recordType,
    required String recordId,
    required String payloadJson,
    required QrSyncTransferStatus status,
    required DateTime importedAt,
  }) async {
    final db = await database;
    await db.insert(
      'qr_imported_operations',
      {
        'operation_id': operationId,
        'sync_id': syncId,
        'teacher_id': teacherId,
        'student_id': studentId,
        'classroom_id': classroomId,
        'record_type': recordType,
        'record_id': recordId,
        'payload_json': payloadJson,
        'status': status.value,
        'imported_at': importedAt.toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<void> markQrSyncOperationsSynced({
    required String syncId,
    required DateTime syncedAt,
  }) async {
    final db = await database;
    await db.update(
      'qr_imported_operations',
      {
        'status': QrSyncTransferStatus.synced.value,
        'synced_at': syncedAt.toUtc().toIso8601String(),
        'error_details': null,
      },
      where: 'sync_id = ?',
      whereArgs: [syncId],
    );
    await db.update(
      'qr_sync_history',
      {
        'status': QrSyncTransferStatus.synced.value,
        'synced_at': syncedAt.toUtc().toIso8601String(),
        'error_details': null,
      },
      where: 'sync_id = ?',
      whereArgs: [syncId],
    );
  }

  Future<void> updateQrSyncHistoryStatus({
    required String syncId,
    required QrSyncTransferStatus status,
    String? errorDetails,
    DateTime? syncedAt,
  }) async {
    final db = await database;
    await db.update(
      'qr_sync_history',
      {
        'status': status.value,
        'error_details': errorDetails,
        if (syncedAt != null) 'synced_at': syncedAt.toUtc().toIso8601String(),
      },
      where: 'sync_id = ?',
      whereArgs: [syncId],
    );
  }

  Future<void> insertQrSyncHistory(QrSyncHistoryItem item) async {
    final db = await database;
    await db.insert(
      'qr_sync_history',
      item.toSqlite(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<QrSyncHistoryItem>> getQrSyncHistoryForTeacher(
    String teacherId,
  ) async {
    final db = await database;
    final rows = await db.query(
      'qr_sync_history',
      where: 'teacher_id = ?',
      whereArgs: [teacherId],
      orderBy: 'created_at DESC',
    );
    return rows.map(QrSyncHistoryItem.fromSqlite).toList();
  }

  Future<void> insertStudentAttemptIfAbsent({
    required String id,
    required String studentId,
    String? classroomId,
    String? questionId,
    String? topicId,
    String? skillId,
    String? selectedOptionId,
    required bool isCorrect,
    String? difficulty,
    double? masteryBefore,
    double? masteryAfter,
    required DateTime attemptedAt,
    required DateTime createdAt,
    String? contentClassId,
    String? operationId,
  }) async {
    final db = await database;
    await db.insert(
      'student_attempts',
      {
        'id': id,
        'student_id': studentId,
        'classroom_id': classroomId,
        'topic': topicId ?? skillId ?? 'General',
        'score': masteryAfter != null ? masteryAfter * 100.0 : null,
        'question_id': questionId,
        'topic_id': topicId,
        'skill_id': skillId,
        'selected_option_id': selectedOptionId,
        'is_correct': isCorrect ? 1 : 0,
        'difficulty': difficulty,
        'mastery_before': masteryBefore,
        'mastery_after': masteryAfter,
        'attempted_at': attemptedAt.toUtc().toIso8601String(),
        'created_at': createdAt.toUtc().toIso8601String(),
        'content_class_id': contentClassId,
        'operation_id': operationId,
        'source': 'qr',
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<void> upsertLessonProgressIfNewer({
    required String id,
    required String studentId,
    String? classroomId,
    required String lessonId,
    required bool isCompleted,
    required int lastSlideIndex,
    DateTime? completedAt,
    required DateTime updatedAt,
    String? operationId,
  }) async {
    final db = await database;
    final existing = await db.query(
      'lesson_progress',
      where: 'student_id = ? AND lesson_id = ?',
      whereArgs: [studentId, lessonId],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      final existingUpdated = DateTime.tryParse(
        existing.first['updated_at']?.toString() ?? '',
      )?.toUtc();
      if (existingUpdated != null && !updatedAt.isAfter(existingUpdated)) {
        return; // Never overwrite newer record with older data
      }
    }
    await db.insert(
      'lesson_progress',
      {
        'id': id,
        'student_id': studentId,
        'classroom_id': classroomId,
        'lesson_id': lessonId,
        'is_completed': isCompleted ? 1 : 0,
        'last_slide_index': lastSlideIndex,
        'completed_at': completedAt?.toUtc().toIso8601String(),
        'updated_at': updatedAt.toUtc().toIso8601String(),
        'operation_id': operationId,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> getStudentAttemptsForStudent(
    String studentId,
  ) async {
    final db = await database;
    return db.query(
      'student_attempts',
      where: 'student_id = ?',
      whereArgs: [studentId],
      orderBy: 'attempted_at DESC',
    );
  }

  Future<List<Map<String, dynamic>>> getLessonProgressForStudent(
    String studentId,
  ) async {
    final db = await database;
    return db.query(
      'lesson_progress',
      where: 'student_id = ?',
      whereArgs: [studentId],
      orderBy: 'updated_at DESC',
    );
  }

  Future<void> upsertStudentAttempts(List<StudentAttemptRecord> attempts) async {
    if (attempts.isEmpty) return;
    final db = await database;
    final batch = db.batch();
    for (final a in attempts) {
      batch.insert(
        'student_attempts',
        a.toSqlite(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<List<StudentAttemptRecord>> getAttemptRecordsForStudents(
    List<String> studentIds,
  ) async {
    if (studentIds.isEmpty) return const [];
    final db = await database;
    final placeholders = List.filled(studentIds.length, '?').join(',');
    final rows = await db.rawQuery(
      'SELECT * FROM student_attempts WHERE student_id IN ($placeholders) ORDER BY attempted_at ASC',
      studentIds,
    );
    return rows.map(StudentAttemptRecord.fromJson).toList();
  }

  Future<List<StudentAttemptRecord>> getAttemptRecordsForStudent(
    String studentId,
  ) {
    return getAttemptRecordsForStudents([studentId]);
  }

  Future<Map<String, int>> getQrSyncStats(String teacherId) async {
    final db = await database;
    final pendingRes = await db.rawQuery(
      "SELECT COUNT(*) FROM sync_queue WHERE user_id = ? AND entity_type = 'qr_student_sync' AND status IN ('pending', 'failed', 'in_progress')",
      [teacherId],
    );
    final receivedRes = await db.rawQuery(
      'SELECT COUNT(*) FROM qr_imported_operations WHERE teacher_id = ?',
      [teacherId],
    );
    final historyRes = await db.rawQuery(
      'SELECT COUNT(*) FROM qr_sync_history WHERE teacher_id = ?',
      [teacherId],
    );
    return {
      'pendingQrSync': Sqflite.firstIntValue(pendingRes) ?? 0,
      'receivedRecords': Sqflite.firstIntValue(receivedRes) ?? 0,
      'historyCount': Sqflite.firstIntValue(historyRes) ?? 0,
    };
  }

  static String encodeJson(Map<String, dynamic> data) => jsonEncode(data);
}
