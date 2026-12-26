import 'package:bei_bei_word/data/database.dart';
import 'package:bei_bei_word/data/stats_dao.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
  });

  test('StatsDao.querySummary 口径与数据库记录一致', () async {
    final db = await openDatabase(
      inMemoryDatabasePath,
      factory: databaseFactoryFfi,
    );
    addTearDown(db.close);
    await createSchema(db);

    await db.insert('study_word', <String, Object?>{
      'book_id': 'cet4',
      'word': 'abandon',
      'repetitions': 1,
      'interval_days': 1,
      'ease_factor': 2.5,
      'status': 'LEARNING',
    });
    await db.insert('study_word', <String, Object?>{
      'book_id': 'cet4',
      'word': 'absorb',
      'repetitions': 2,
      'interval_days': 6,
      'ease_factor': 2.6,
      'status': 'REVIEWING',
    });
    await db.insert('study_word', <String, Object?>{
      'book_id': 'cet4',
      'word': 'academic',
      'repetitions': 0,
      'interval_days': 0,
      'ease_factor': 2.5,
      'status': 'NEW',
    });
    await db.insert('review_log', <String, Object?>{
      'word_id': 1,
      'grade': 5,
      'reviewed_at': '2026-01-01T09:00:00',
    });
    await db.insert('review_log', <String, Object?>{
      'word_id': 1,
      'grade': 5,
      'reviewed_at': '2026-01-02T09:00:00',
    });
    await db.insert('study_event', <String, Object?>{
      'word_id': 1,
      'event': 'DONE',
      'created_at': '2026-01-01T09:00:00',
    });
    await db.insert('study_event', <String, Object?>{
      'word_id': 1,
      'event': 'DONE',
      'created_at': '2026-01-02T09:00:00',
    });
    await db.insert('study_session', <String, Object?>{
      'started_at': '2026-01-01T09:00:00',
      'ended_at': '2026-01-01T09:10:00',
    });
    await db.insert('study_session', <String, Object?>{
      'started_at': '2026-01-03T09:00:00',
      'ended_at': null,
    });

    final summary = await StatsDao.querySummary(db);
    expect(summary.learnedWordCount, 2);
    expect(summary.reviewedWordCount, 1);
    expect(summary.totalStudyWordCount, 2);
    expect(summary.totalStudyDurationSec, 600);
  });
}
