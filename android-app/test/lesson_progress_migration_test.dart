import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:shikshaedge/core/database/database_helper.dart';
import 'package:shikshaedge/repositories/content_repository.dart';
import 'package:shikshaedge/repositories/progress_repository.dart';

void main() {
  sqfliteFfiInit();
  final factory = databaseFactoryFfi;

  late Database db;

  setUp(() async {
    db = await factory.openDatabase(inMemoryDatabasePath);
    DatabaseHelper.setTestDatabase(db);
  });

  tearDown(() async {
    DatabaseHelper.setTestDatabase(null);
    await db.close();
  });

  Future<void> seedStudentAndLesson(Database targetDb, {required String studentId}) async {
    await targetDb.insert(
      'classes',
      {
        'id': 'class_5',
        'name': 'Class 5',
        'grade_level': 5,
        'is_active': 1,
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
    await targetDb.insert('students', {
      'id': studentId,
      'name': 'Ananya',
      'class_id': 'class_5',
      'preferred_language': 'en',
      'avatar_id': 'avatar_owl',
      'created_at': '2026-01-01T00:00:00Z',
      'last_active_at': '2026-01-01T00:00:00Z',
    });
    await targetDb.insert('subjects', {
      'id': 'c05_math',
      'class_id': 'class_5',
      'name': 'Mathematics',
      'name_kn': 'ಗಣಿತ',
      'icon_name': 'calculate',
      'color_hex': '#4F46E5',
      'order_index': 1,
    });
    await targetDb.insert('topics', {
      'id': 'c05_math_ch01',
      'subject_id': 'c05_math',
      'title': '5-Digit Numbers',
      'title_kn': '5-ಅಂಕಿಯ ಸಂಖ್ಯೆಗಳು',
      'description': 'Numbers',
      'order_index': 1,
    });
    await targetDb.insert('skills', {
      'id': 'c05_math_ch01_skill',
      'topic_id': 'c05_math_ch01',
      'name': '5-Digit Numbers',
      'name_kn': '5-ಅಂಕಿಯ ಸಂಖ್ಯೆಗಳು',
    });
    await targetDb.insert('lessons', {
      'id': 'lesson_c05_math_ch01',
      'topic_id': 'c05_math_ch01',
      'skill_id': 'c05_math_ch01_skill',
      'title': '5-Digit Numbers',
      'title_kn': '5-ಅಂಕಿಯ ಸಂಖ್ಯೆಗಳು',
      'content_json': '[]',
      'order_index': 1,
    });
  }

  test('v7 -> v8 upgrade adds last_read_at non-destructively and getLastStartedLesson succeeds', () async {
    await DatabaseHelper.instance.createDatabaseForTest(db, 8);
    // Simulate a legacy v7 lesson_progress table without last_read_at
    await db.execute('DROP TABLE lesson_progress');
    await db.execute('''
      CREATE TABLE lesson_progress (
        id TEXT PRIMARY KEY,
        student_id TEXT NOT NULL,
        lesson_id TEXT NOT NULL,
        is_completed INTEGER NOT NULL DEFAULT 0,
        last_slide_index INTEGER NOT NULL DEFAULT 0,
        completed_at TEXT,
        UNIQUE(student_id, lesson_id)
      )
    ''');

    await seedStudentAndLesson(db, studentId: 'stu_legacy');
    await db.insert('lesson_progress', {
      'id': 'stu_legacy_lesson_c05_math_ch01',
      'student_id': 'stu_legacy',
      'lesson_id': 'lesson_c05_math_ch01',
      'is_completed': 1,
      'last_slide_index': 3,
      'completed_at': '2026-01-02T10:00:00Z',
    });

    await DatabaseHelper.instance.upgradeDatabaseForTest(db, 7, 8);

    final cols = await db.rawQuery('PRAGMA table_info(lesson_progress)');
    expect(cols.any((c) => c['name'] == 'last_read_at'), isTrue);

    final rows = await db.query('lesson_progress', where: 'student_id = ?', whereArgs: ['stu_legacy']);
    expect(rows.single['last_read_at'], '2026-01-02T10:00:00Z');

    final lastLesson = await ProgressRepository().getLastStartedLesson('stu_legacy');
    expect(lastLesson, isNotNull);
    expect(lastLesson!['lesson_id'], 'lesson_c05_math_ch01');
  });

  test('Fresh v8 schema returns null for new student and records last_read_at on saveLessonProgress', () async {
    await DatabaseHelper.instance.createDatabaseForTest(db, 8);
    await seedStudentAndLesson(db, studentId: 'stu_new');

    final cols = await db.rawQuery('PRAGMA table_info(lesson_progress)');
    expect(cols.any((c) => c['name'] == 'last_read_at'), isTrue);

    final progressRepo = ProgressRepository();
    expect(await progressRepo.getLastStartedLesson('stu_new'), isNull);

    await ContentRepository().saveLessonProgress(
      studentId: 'stu_new',
      lessonId: 'lesson_c05_math_ch01',
      lastSlideIndex: 2,
      isCompleted: false,
    );

    final saved = await db.query('lesson_progress', where: 'student_id = ?', whereArgs: ['stu_new']);
    expect(saved.single['last_read_at'], isNotNull);

    final lastLesson = await progressRepo.getLastStartedLesson('stu_new');
    expect(lastLesson, isNotNull);
    expect(lastLesson!['lesson_title'], '5-Digit Numbers');
  });
}
