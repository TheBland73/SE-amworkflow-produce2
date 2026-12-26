/// 词书 JSON 资源导入服务。
///
/// 读取 `assets/books/cet4_high_freq.json` 与 `assets/books/cet6_high_freq.json`，
/// 校验 schema 与 `(bookId, word)` 唯一性后，在单个事务内写入 `book` / `word`
/// 并把 `app_meta.seed_imported` 置为 `1`；重复调用幂等返回 `booksImported = 0`。
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:sqflite/sqflite.dart';

import '../core/app_error.dart';
import '../core/app_logger.dart';
import '../core/constants.dart';
import '../data/app_database.dart';
import '../data/dao/book_dao.dart';
import '../data/dao/pref_dao.dart';
import '../data/dao/word_dao.dart';
import '../data/models/book.dart';
import '../data/models/word.dart';

class SeedResult {
  const SeedResult({
    required this.success,
    this.booksImported = 0,
    this.wordsImported = 0,
    this.cet4Count = 0,
    this.cet6Count = 0,
    this.errorCode,
    this.message,
  });

  factory SeedResult.fail(String errorCode, [String? message]) => SeedResult(
        success: false,
        errorCode: errorCode,
        message: message ?? ErrorCodes.messageOf(errorCode),
      );

  final bool success;
  final int booksImported;
  final int wordsImported;
  final int cet4Count;
  final int cet6Count;
  final String? errorCode;
  final String? message;

  Map<String, Object?> toJson() => <String, Object?>{
        'success': success,
        'booksImported': booksImported,
        'wordsImported': wordsImported,
        'cet4Count': cet4Count,
        'cet6Count': cet6Count,
        'errorCode': errorCode,
        if (message != null) 'message': message,
      };

  @override
  String toString() => 'SeedResult(${toJson()})';
}

class _ImportFailure implements Exception {
  _ImportFailure(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => '_ImportFailure($code: $message)';
}

class SeedImporter {
  SeedImporter._();

  static const Map<String, String> assetBooks = <String, String>{
    'assets/books/cet4_high_freq.json': AppConstants.bookCet4,
    'assets/books/cet6_high_freq.json': AppConstants.bookCet6,
  };

  /// 导入全部内置词书。
  ///
  /// 可在启动时以应用数据库调用；测试可传入 `sqflite_common_ffi` 内存库。
  static Future<SeedResult> importAll([Database? db]) async {
    final database = db ?? await AppDatabase.instance.database;
    try {
      await createSchema(database);
      if (await PrefDao.isSeedImported(database)) {
        final cet4Count = await WordDao.countByBook(database, AppConstants.bookCet4);
        final cet6Count = await WordDao.countByBook(database, AppConstants.bookCet6);
        return SeedResult(
          success: true,
          booksImported: 0,
          wordsImported: 0,
          cet4Count: cet4Count,
          cet6Count: cet6Count,
        );
      }

      final parsedBooks = <Book>[];
      final wordsByBook = <String, List<Word>>{};
      for (final entry in assetBooks.entries) {
        final raw = await _readAsset(entry.key);
        final parsed = _parseBook(raw, expectedBookId: entry.value);
        if (wordsByBook.containsKey(parsed.book.bookId)) {
          throw _ImportFailure(
            ErrorCodes.assetParse,
            '词书标识重复：${parsed.book.bookId}',
          );
        }
        parsedBooks.add(parsed.book);
        wordsByBook[parsed.book.bookId] = parsed.words;
      }

      final expectedIds = assetBooks.values.toSet();
      if (parsedBooks.length != expectedIds.length ||
          !expectedIds.every(
            (id) => parsedBooks.any((book) => book.bookId == id),
          )) {
        throw _ImportFailure(ErrorCodes.assetParse, '内置词书不完整');
      }

      var insertedWords = 0;
      await database.transaction((txn) async {
        for (final book in parsedBooks) {
          final words = wordsByBook[book.bookId] ?? const <Word>[];
          await BookDao.insertBook(
            txn,
            book.copyWith(wordCount: words.length),
          );
          for (final word in words) {
            await WordDao.insertWord(txn, word);
            insertedWords++;
          }
        }
        await PrefDao.setSeedImported(txn, imported: true);
        await PrefDao.setSchemaVersion(txn, AppConstants.schemaVersion);
      });

      final cet4Count = wordsByBook[AppConstants.bookCet4]?.length ?? 0;
      final cet6Count = wordsByBook[AppConstants.bookCet6]?.length ?? 0;
      return SeedResult(
        success: true,
        booksImported: parsedBooks.length,
        wordsImported: insertedWords,
        cet4Count: cet4Count,
        cet6Count: cet6Count,
      );
    } on _ImportFailure catch (failure) {
      AppLogger.warn('词书导入失败 ${failure.code}: ${failure.message}');
      await PrefDao.setSeedImported(database, imported: false);
      return SeedResult.fail(failure.code, failure.message);
    } catch (error, stackTrace) {
      AppLogger.error('词书导入异常，事务已回滚', error: error, stackTrace: stackTrace);
      await PrefDao.setSeedImported(database, imported: false);
      return SeedResult.fail(
        ErrorCodes.importRollback,
        '词库导入失败：$error',
      );
    }
  }

  static Future<String> _readAsset(String assetPath) async {
    try {
      final file = File(assetPath);
      if (await file.exists()) {
        return await file.readAsString();
      }
    } catch (_) {
      // 资源无法以文件访问时回退到 Flutter 资源包。
    }
    try {
      return await rootBundle.loadString(assetPath);
    } catch (_) {
      throw _ImportFailure(
        ErrorCodes.assetMissing,
        '${ErrorCodes.messageOf(ErrorCodes.assetMissing)}：$assetPath',
      );
    }
  }

  static ({Book book, List<Word> words}) _parseBook(
    String raw, {
    required String expectedBookId,
  }) {
    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } catch (_) {
      throw _ImportFailure(ErrorCodes.assetParse, '词书 JSON 无法解析');
    }
    if (decoded is! Map) {
      throw _ImportFailure(ErrorCodes.assetParse, '词书 JSON 顶层必须是对象');
    }
    final map = Map<String, Object?>.from(decoded);
    final bookId = map['bookId'];
    final bookName = map['bookName'];
    final level = map['level'];
    final version = map['version'];
    final wordsRaw = map['words'];
    if (bookId is! String || bookId != expectedBookId) {
      throw _ImportFailure(
        ErrorCodes.assetParse,
        'bookId 缺失或与资源不匹配：$bookId',
      );
    }
    if (bookName is! String || bookName.trim().isEmpty) {
      throw _ImportFailure(ErrorCodes.assetParse, 'bookName 缺失');
    }
    if (level is! String || level.trim().isEmpty) {
      throw _ImportFailure(ErrorCodes.assetParse, 'level 缺失');
    }
    if (version is! String || version.trim().isEmpty) {
      throw _ImportFailure(ErrorCodes.assetParse, 'version 缺失');
    }
    if (wordsRaw is! List || wordsRaw.isEmpty) {
      throw _ImportFailure(ErrorCodes.assetParse, 'words 必须为非空数组');
    }

    final seenWords = <String>{};
    final words = <Word>[];
    for (final item in wordsRaw) {
      if (item is! Map) {
        throw _ImportFailure(ErrorCodes.assetParse, '词条必须为对象');
      }
      final itemMap = Map<String, Object?>.from(item);
      final word = itemMap['word'];
      final meaning = itemMap['meaning'];
      final phonetic = itemMap['phonetic'];
      final sentence = itemMap['sentence'];
      if (word is! String || word.trim().isEmpty) {
        throw _ImportFailure(ErrorCodes.assetParse, 'word 不能为空');
      }
      if (meaning is! String || meaning.trim().isEmpty) {
        throw _ImportFailure(ErrorCodes.assetParse, 'meaning 不能为空：$word');
      }
      if (phonetic != null && phonetic is! String) {
        throw _ImportFailure(ErrorCodes.assetParse, 'phonetic 类型不合法：$word');
      }
      if (sentence != null && sentence is! String) {
        throw _ImportFailure(ErrorCodes.assetParse, 'sentence 类型不合法：$word');
      }
      if (!seenWords.add(word)) {
        throw _ImportFailure(ErrorCodes.assetParse, '词条重复：$word');
      }
      words.add(
        Word(
          bookId: bookId,
          word: word,
          phonetic: (phonetic as String?) ?? '',
          meaning: meaning,
          sentence: (sentence as String?) ?? '',
        ),
      );
    }

    return (
      book: Book(
        bookId: bookId,
        bookName: bookName,
        level: level,
        version: version,
        wordCount: words.length,
      ),
      words: words,
    );
  }
}
