import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';
import '../core/config/app_config.dart';
import '../core/database/database_helper.dart';
import '../models/models.dart';

class StudentRepository {
  final DatabaseHelper _dbHelper;
  final Uuid _uuid = const Uuid();

  StudentRepository({DatabaseHelper? dbHelper})
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  Future<List<Student>> getAllStudents() async {
    final db = await _dbHelper.database;
    final rows = await db.query('students', orderBy: 'last_active_at DESC');
    return rows.map((r) => Student.fromMap(r)).toList();
  }

  Future<Student?> getActiveStudent() async {
    final prefs = await SharedPreferences.getInstance();
    final activeId = prefs.getString(AppConfig.keyActiveStudentId);

    final db = await _dbHelper.database;
    if (activeId != null) {
      final rows = await db.query(
        'students',
        where: 'id = ?',
        whereArgs: [activeId],
      );
      if (rows.isNotEmpty) {
        return Student.fromMap(rows.first);
      }
    }

    // Fallback: pick the most recently active student if any exists
    final all = await getAllStudents();
    if (all.isNotEmpty) {
      await setActiveStudent(all.first.id);
      return all.first;
    }
    return null;
  }

  Future<void> setActiveStudent(String studentId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConfig.keyActiveStudentId, studentId);

    final db = await _dbHelper.database;
    await db.update(
      'students',
      {'last_active_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [studentId],
    );
  }

  Future<Student> createStudent({
    String? id,
    String? username,
    required String name,
    required String classId,
    required String preferredLanguage,
    required String avatarId,
    String? phoneNumber,
    String? schoolName,
    String? schoolAddress,
    String? district,
    String? state,
    String? classroomCode,
    String? classroomId,
    String? classroomName,
    String? classroomSection,
    bool skipProfileQueue = false,
  }) async {
    final db = await _dbHelper.database;
    final now = DateTime.now();
    final student = Student(
      id: id ?? _uuid.v4(),
      username: username?.trim().isNotEmpty == true ? username!.trim() : null,
      name: name.trim(),
      classId: classId,
      preferredLanguage: preferredLanguage,
      avatarId: avatarId,
      phoneNumber: phoneNumber?.trim().isNotEmpty == true ? phoneNumber!.trim() : null,
      schoolName: schoolName?.trim().isNotEmpty == true ? schoolName!.trim() : null,
      schoolAddress: schoolAddress?.trim().isNotEmpty == true ? schoolAddress!.trim() : null,
      district: district?.trim().isNotEmpty == true ? district!.trim() : null,
      state: state?.trim().isNotEmpty == true ? state!.trim() : null,
      classroomCode: classroomCode?.trim().isNotEmpty == true ? classroomCode!.trim() : null,
      classroomId: classroomId,
      classroomName: classroomName,
      classroomSection: classroomSection,
      createdAt: now,
      lastActiveAt: now,
      updatedAt: now,
    );

    await db.insert('students', student.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    await setActiveStudent(student.id);

    // Save language preference
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConfig.keyLanguage, preferredLanguage);

    if (!skipProfileQueue) {
      // Enqueue student profile for cloud synchronization
      await db.insert('sync_queue', {
        'id': _uuid.v4(),
        'entity_type': 'student_profile',
        'entity_id': student.id,
        'payload_json': json.encode(student.toMap()),
        'created_at': now.toIso8601String(),
        'retry_count': 0,
        'status': 'pending',
      });
    }

    return student;
  }

  Future<void> updateStudent(Student student, {bool skipProfileQueue = false}) async {
    final db = await _dbHelper.database;
    await db.update(
      'students',
      student.toMap(),
      where: 'id = ?',
      whereArgs: [student.id],
    );

    if (!skipProfileQueue) {
      // Enqueue profile update for cloud synchronization
      await db.insert('sync_queue', {
        'id': _uuid.v4(),
        'entity_type': 'student_profile',
        'entity_id': student.id,
        'payload_json': json.encode(student.toMap()),
        'created_at': DateTime.now().toIso8601String(),
        'retry_count': 0,
        'status': 'pending',
      });
    }
  }

  Future<void> saveJoinRequest(ClassroomJoinRequestInfo request) async {
    final db = await _dbHelper.database;
    await db.insert(
      'classroom_join_requests',
      request.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<ClassroomJoinRequestInfo?> getLatestJoinRequest(String studentId) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'classroom_join_requests',
      where: 'student_id = ?',
      whereArgs: [studentId],
      orderBy: 'requested_at DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return ClassroomJoinRequestInfo.fromMap(rows.first, fallbackStudentId: studentId);
  }
}
