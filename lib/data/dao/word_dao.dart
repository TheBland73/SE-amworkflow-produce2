/// 词条表 DAO。
library;

import 'package:sqflite/sqflite.dart';

import '../models/word.dart';

class WordDao {
  WordDao._();

  static Future<int> insertWord(DatabaseExecutor db, Word word) async {
    return db.insert('word', word.toMap());
  }

  static Future<List<Word>> getWordsByBook(
    DatabaseExecutor db,
    String bookId, {
    int? limit,
    int? offset,
  }) async {
    final rows = await db.query(
      'word',
      where: 'book_id = ?',
      whereArgs: <Object?>[bookId],
      orderBy: 'id ASC',
      limit: limit,
      offset: offset,
    );
    return rows.map(Word.fromMap).toList(growable: false);
  }

  static Future<List<Word>> getAllWords(DatabaseExecutor db) async {
    final rows = await db.query('word', orderBy: 'id ASC');
    return rows.map(Word.fromMap).toList(growable: false);
  }

  static Future<int> countByBook(DatabaseExecutor db, String bookId) async {
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM word WHERE book_id = ?',
      <Object?>[bookId],
    );
    return _readCount(rows);
  }

  static Future<int> countAll(DatabaseExecutor db) async {
    final rows = await db.rawQuery('SELECT COUNT(*) AS c FROM word');
    return _readCount(rows);
  }

  static Future<Word?> getWordById(DatabaseExecutor db, int id) async {
    final rows = await db.query(
      'word',
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return Word.fromMap(rows.first);
  }

  static Future<Word?> getWordByBookAndWord(
    DatabaseExecutor db,
    String bookId,
    String word,
  ) async {
    final rows = await db.query(
      'word',
      where: 'book_id = ? AND word = ?',
      whereArgs: <Object?>[bookId, word],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return Word.fromMap(rows.first);
  }

  static int _readCount(List<Map<String, Object?>> rows) {
    if (rows.isEmpty) {
      return 0;
    }
    return (rows.first['c'] as num?)?.toInt() ?? 0;
  }
}
