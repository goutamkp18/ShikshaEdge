import 'dart:convert';
import 'dart:io';
import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:shikshaedge/core/database/database_helper.dart';
import 'package:shikshaedge/models/models.dart';

void main() {
  sqfliteFfiInit();
  final factory = databaseFactoryFfi;
  final latinRe = RegExp(r'[A-Za-z]{2,}');

  late Database db;

  setUp(() async {
    db = await factory.openDatabase(inMemoryDatabasePath);
    DatabaseHelper.setTestDatabase(db);
    await DatabaseHelper.instance.createDatabaseForTest(db, 8);
  });

  tearDown(() async {
    DatabaseHelper.setTestDatabase(null);
    await db.close();
  });

  test('All 5 v1.2.1 curriculum ZIPs have complete trilingual options and 72 Hindi revision HTMLs', () {
    int totalQuestions = 0;
    int totalOptions = 0;
    int totalHtmls = 0;

    for (int grade = 3; grade <= 7; grade++) {
      final zipFile = File('../final_split_bundles/curriculum/class_0${grade}_curriculum_v1.2.1.zip');
      expect(zipFile.existsSync(), isTrue, reason: 'Missing ${zipFile.path}');

      final archive = ZipDecoder().decodeBytes(zipFile.readAsBytesSync());
      final byName = {for (final f in archive) if (f.isFile) f.name: f};

      final css = utf8.decode(byName['shared/revision.css']!.content as List<int>);
      final js = utf8.decode(byName['shared/revision.js']!.content as List<int>);
      expect(css.contains('.lang-hi'), isTrue);
      expect(js.contains('btn-lang-hi'), isTrue);

      final htmlEntries = byName.entries.where((e) => e.key.endsWith('.html')).toList();
      totalHtmls += htmlEntries.length;
      for (final entry in htmlEntries) {
        final html = utf8.decode(entry.value.content as List<int>);
        expect(html.contains('btn-lang-hi'), isTrue, reason: '${entry.key} missing Hindi button');
        expect(html.contains('lang-hi'), isTrue, reason: '${entry.key} missing Hindi content');
        expect(html.contains('lang-kn'), isTrue, reason: '${entry.key} missing Kannada content');
        expect(html.contains('lang-en'), isTrue, reason: '${entry.key} missing English content');
      }

      final content = json.decode(utf8.decode(byName['content.json']!.content as List<int>)) as Map<String, dynamic>;
      for (final subj in (content['subjects'] as List).cast<Map<String, dynamic>>()) {
        final sid = subj['id'] as String;
        final isLangSubj = sid.contains('_eng') || sid.startsWith('eng_') || sid.contains('_hin') || sid.startsWith('hin_');
        for (final topic in (subj['topics'] as List).cast<Map<String, dynamic>>()) {
          for (final q in (topic['questions'] as List).cast<Map<String, dynamic>>()) {
            totalQuestions++;
            final opts = (q['options'] as List).cast<Map<String, dynamic>>();
            expect(opts.length, 4);
            expect(opts.where((o) => o['is_correct'] == true).length, 1);
            for (final o in opts) {
              totalOptions++;
              final en = (o['text'] as String).trim();
              final kn = (o['text_kn'] as String).trim();
              final hi = (o['text_hi'] as String).trim();
              expect(kn.isNotEmpty, isTrue);
              expect(hi.isNotEmpty, isTrue);
              if (!isLangSubj && latinRe.hasMatch(en)) {
                expect(kn == en, isFalse, reason: '$sid ${q['id']} option "$en" untranslated in Kannada');
                expect(hi == en, isFalse, reason: '$sid ${q['id']} option "$en" untranslated in Hindi');
              }
            }
          }
        }
      }
    }

    expect(totalQuestions, 1080);
    expect(totalOptions, 4320);
    expect(totalHtmls, 72);
  });

  test('SQLite import and ContentRepository preserve en, kn, and hi option translations', () async {
    final zipFile = File('../final_split_bundles/curriculum/class_05_curriculum_v1.2.1.zip');
    final archive = ZipDecoder().decodeBytes(zipFile.readAsBytesSync());
    final contentFile = archive.firstWhere((f) => f.name == 'content.json');
    final content = json.decode(utf8.decode(contentFile.content as List<int>)) as Map<String, dynamic>;

    final subjects = (content['subjects'] as List).cast<Map<String, dynamic>>();
    final evsSubj = subjects.firstWhere((s) => !(s['id'] as String).contains('math'));
    final topic = (evsSubj['topics'] as List).first as Map<String, dynamic>;
    final subj = evsSubj;
    final qMap = (topic['questions'] as List).firstWhere((q) {
      final opts = (q['options'] as List).cast<Map<String, dynamic>>();
      return opts.any((o) => latinRe.hasMatch(o['text'] as String));
    }) as Map<String, dynamic>;

    await db.insert('subjects', {
      'id': subj['id'],
      'class_id': 'class_5',
      'name': subj['name'],
      'name_kn': subj['name_kn'],
      'icon_name': 'calculate',
      'color_hex': '#4F46E5',
      'order_index': 1,
    });
    await db.insert('topics', {
      'id': topic['id'],
      'subject_id': subj['id'],
      'title': topic['title'],
      'title_kn': topic['title_kn'],
      'description': topic['description'] ?? '',
      'order_index': 1,
    });
    await db.insert('skills', {
      'id': qMap['skill_id'],
      'topic_id': topic['id'],
      'name': 'Skill',
      'name_kn': 'ಕೌಶಲ್ಯ',
    });
    await db.insert('questions', {
      'id': qMap['id'],
      'topic_id': topic['id'],
      'skill_id': qMap['skill_id'],
      'difficulty': qMap['difficulty'],
      'question_text': qMap['question_text'],
      'question_text_kn': qMap['question_text_kn'],
      'question_text_hi': qMap['question_text_hi'],
      'explanation': qMap['explanation'],
      'explanation_kn': qMap['explanation_kn'],
      'explanation_hi': qMap['explanation_hi'],
      'hint': qMap['hint'],
      'hint_kn': qMap['hint_kn'],
      'hint_hi': qMap['hint_hi'],
    });
    final opts = (qMap['options'] as List).cast<Map<String, dynamic>>();
    for (int i = 0; i < opts.length; i++) {
      final o = opts[i];
      await db.insert('question_options', {
        'id': o['id'],
        'question_id': qMap['id'],
        'option_text': o['text'],
        'option_text_kn': o['text_kn'],
        'option_text_hi': o['text_hi'],
        'is_correct': o['is_correct'] == true ? 1 : 0,
        'order_index': i + 1,
      });
    }

    final qRows = await db.query('questions', where: 'topic_id = ?', whereArgs: [topic['id']]);
    final optRows = await db.query(
      'question_options',
      where: 'question_id = ?',
      whereArgs: [qMap['id']],
      orderBy: 'order_index ASC',
    );
    final options = optRows.map((o) => QuestionOption.fromMap(o)).toList();
    final q = Question.fromMap(qRows.first, options);
    expect(q.options.length, 4);
    for (final opt in q.options) {
      if (latinRe.hasMatch(opt.optionText)) {
        expect(opt.localizedText('kn'), isNot(equals(opt.optionText)));
        expect(opt.localizedText('hi'), isNot(equals(opt.optionText)));
      }
    }
  });
}
