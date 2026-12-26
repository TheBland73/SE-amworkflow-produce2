/// 复习日志表 DAO。
library;

import 'package:sqflite/sqflite.dart';

import '../models/review_log.dart';

class ReviewLogDao {
  ReviewLogDao._();

  static Future<int> insertLog(DatabaseExecutor db, ReviewLog log) async {
    return db.insert('review_log', log.toMap());
  }

  static Future<List<ReviewLog>> listByWord(
    DatabaseExecutor db,
    int wordId,
  ) async {
    final rows = await db.query(
      'review_log',
      where: 'word_id = ?',
      whereArgs: <Object?>[wordId],
      orderBy: 'reviewed_at ASC, id ASC',
    );
    return rows.map(ReviewLog.fromMap).toList(growable: false);
  }

  static Future<List<ReviewLog>> listAll(DatabaseExecutor db) async {
    final rows = await db.query('review_log', orderBy: 'reviewed_at ASC, id ASC');
    return rows.map(ReviewLog.fromMap).toList(growable: false);
  }

  static Future<int> countDistinctWords(DatabaseExecutor db) async {
    final rows = await db.rawQuery(
      'SELECT COUNT(DISTINCT word_id) AS c FROM review_log',
    );
    return (rows.first['c'] as num?)?.toInt() ?? 0;
  }
}
