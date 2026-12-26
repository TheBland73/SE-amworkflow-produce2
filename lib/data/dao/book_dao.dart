/// 词书表 DAO。
library;

import 'package:sqflite/sqflite.dart';

import '../models/book.dart';

class BookDao {
  BookDao._();

  static Future<void> insertBook(
    DatabaseExecutor db,
    Book book, {
    bool replace = true,
  }) async {
    await db.insert(
      'book',
      book.toMap(),
      conflictAlgorithm: replace ? ConflictAlgorithm.replace : ConflictAlgorithm.abort,
    );
  }

  static Future<Book?> getBook(DatabaseExecutor db, String bookId) async {
    final rows = await db.query(
      'book',
      where: 'book_id = ?',
      whereArgs: <Object?>[bookId],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return Book.fromMap(rows.first);
  }

  static Future<List<Book>> listBooks(DatabaseExecutor db) async {
    final rows = await db.query('book', orderBy: 'book_id ASC');
    return rows.map(Book.fromMap).toList(growable: false);
  }

  static Future<bool> exists(DatabaseExecutor db, String bookId) async {
    final rows = await db.query(
      'book',
      columns: <String>['book_id'],
      where: 'book_id = ?',
      whereArgs: <Object?>[bookId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  static Future<void> updateWordCount(
    DatabaseExecutor db,
    String bookId,
    int wordCount,
  ) async {
    await db.update(
      'book',
      <String, Object?>{'word_count': wordCount},
      where: 'book_id = ?',
      whereArgs: <Object?>[bookId],
    );
  }
}
