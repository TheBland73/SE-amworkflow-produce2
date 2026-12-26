/// 单词学习记录表 DAO。
library;

import 'package:sqflite/sqflite.dart';

import '../../core/constants.dart';
import '../models/study_word.dart';

class StudyDao {
  StudyDao._();

  static Future<StudyWord?> getByWordId(DatabaseExecutor db, int wordId) async {
    final rows = await db.query(
      'study_word',
      where: 'word_id = ?',
      whereArgs: <Object?>[wordId],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return StudyWord.fromMap(rows.first);
  }

  static Future<StudyWord?> getByBookAndWord(
    DatabaseExecutor db,
    String bookId,
    String word,
  ) async {
    final rows = await db.query(
      'study_word',
      where: 'book_id = ? AND word = ?',
      whereArgs: <Object?>[bookId, word],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return StudyWord.fromMap(rows.first);
  }

  /// 按 word_id 写入或更新学习记录。
  static Future<void> upsert(DatabaseExecutor db, StudyWord record) async {
    final existing = await getByWordId(db, record.wordId);
    if (existing == null) {
      await db.insert('study_word', record.toMap());
      return;
    }
    final values = record.toMap()..remove('word_id');
    await db.update(
      'study_word',
      values,
      where: 'word_id = ?',
      whereArgs: <Object?>[record.wordId],
    );
  }

  static Future<List<StudyWord>> listByBook(
    DatabaseExecutor db,
    String bookId,
  ) async {
    final rows = await db.rawQuery(
      '''
      SELECT sw.* FROM study_word sw
      INNER JOIN word w ON w.id = sw.word_id
      WHERE w.book_id = ?
      ORDER BY sw.next_review_at ASC, sw.word_id ASC
      ''',
      <Object?>[bookId],
    );
    return rows.map(StudyWord.fromMap).toList(growable: false);
  }

  /// 待复习队列：已学词条且 next_review_at <= now，按 next_review_at 升序。
  static Future<List<StudyWord>> listDue(
    DatabaseExecutor db,
    String bookId,
    DateTime now,
  ) async {
    final rows = await db.rawQuery(
      '''
      SELECT sw.* FROM study_word sw
      INNER JOIN word w ON w.id = sw.word_id
      WHERE w.book_id = ?
        AND sw.status != ?
        AND sw.next_review_at IS NOT NULL
        AND sw.next_review_at <= ?
      ORDER BY sw.next_review_at ASC, sw.word_id ASC
      ''',
      <Object?>[bookId, AppConstants.statusNew, now.millisecondsSinceEpoch],
    );
    return rows.map(StudyWord.fromMap).toList(growable: false);
  }

  /// 当前词书中处于 NEW / LEARNING 且未超每日目标的候选词。
  static Future<List<StudyWord>> listLearnable(
    DatabaseExecutor db,
    String bookId,
  ) async {
    final rows = await db.rawQuery(
      '''
      SELECT sw.* FROM study_word sw
      INNER JOIN word w ON w.id = sw.word_id
      WHERE w.book_id = ?
        AND sw.status IN (?, ?)
      ORDER BY sw.word_id ASC
      ''',
      <Object?>[
        bookId,
        AppConstants.statusNew,
        AppConstants.statusLearning,
      ],
    );
    return rows.map(StudyWord.fromMap).toList(growable: false);
  }

  static Future<int> countLearned(
    DatabaseExecutor db, {
    String? bookId,
  }) async {
    final buffer = StringBuffer(
      'SELECT COUNT(DISTINCT sw.word_id) AS c FROM study_word sw '
      'INNER JOIN word w ON w.id = sw.word_id WHERE sw.repetitions > 0',
    );
    final args = <Object?>[];
    if (bookId != null) {
      buffer.write(' AND w.book_id = ?');
      args.add(bookId);
    }
    final rows = await db.rawQuery(buffer.toString(), args);
    return (rows.first['c'] as num?)?.toInt() ?? 0;
  }
}
