import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../domain/day_key.dart';
import '../domain/models.dart';
import '../domain/sm2.dart';

typedef AssetLoader = Future<String> Function(String assetKey);

class AuthException implements Exception {
  const AuthException(this.message);
  final String message;
  @override
  String toString() => message;
}

class AuthUser {
  const AuthUser({required this.id, required this.nickname});
  final int id;
  final String nickname;
}

class SignResult {
  const SignResult({required this.alreadySigned, required this.streak});
  final bool alreadySigned;
  final int streak;
}

class WordValidationException implements Exception {
  const WordValidationException(this.message);
  final String message;
  @override
  String toString() => message;
}

const _assetBooks = <String, String>{
  'cet4': 'assets/words/cet4_high_freq.json',
  'cet6': 'assets/words/cet6_high_freq.json',
};

class AppDatabase {
  AppDatabase({
    DatabaseFactory? factory,
    String? databasePath,
    AssetLoader? assetLoader,
  })  : _factory = factory,
        _explicitPath = databasePath,
        _assetLoader = assetLoader;

  final DatabaseFactory? _factory;
  final String? _explicitPath;
  final AssetLoader? _assetLoader;
  late Database db;

  static Future<int> seedWords(Database db, AssetLoader loader) async {
    final before = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM words'),
    )!;
    await db.transaction((txn) async {
      for (final entry in _assetBooks.entries) {
        final raw = await loader(entry.value);
        final decoded = jsonDecode(raw);
        if (decoded is! List) {
          throw WordValidationException('${entry.value} 根节点必须是数组');
        }
        for (var i = 0; i < decoded.length; i++) {
          final item = decoded[i];
          if (item is! Map) {
            throw WordValidationException('${entry.key}[$i] 不是对象');
          }
          final word = item['word'];
          final phonetic = item['phonetic'];
          final definition = item['definition'];
          final example = item['example'];
          if (word is! String ||
              word.trim().isEmpty ||
              definition is! String ||
              definition.trim().isEmpty ||
              phonetic is! String ||
              example is! String) {
            throw WordValidationException(
              '${entry.key}[$i] 缺少 word/phonetic/definition/example',
            );
          }
          await txn.insert(
              'words',
              {
                'book_code': entry.key,
                'word': word.trim(),
                'phonetic': phonetic.trim(),
                'definition': definition.trim(),
                'example': example.trim(),
              },
              conflictAlgorithm: ConflictAlgorithm.ignore);
        }
      }
    });
    final after = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM words'),
    )!;
    return after - before;
  }

  Future<void> openAndSeed() async {
    final factory = _factory ?? databaseFactory;
    final path = _explicitPath ??
        p.join(await factory.getDatabasesPath(), 'beibei_words.db');
    db = await factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (database, version) async {
          await database.execute(
            'CREATE TABLE words (id INTEGER PRIMARY KEY AUTOINCREMENT, book_code TEXT NOT NULL, word TEXT NOT NULL, phonetic TEXT NOT NULL, definition TEXT NOT NULL, example TEXT NOT NULL, UNIQUE(book_code, word))',
          );
          await database.execute(
            'CREATE TABLE progress (word_id INTEGER PRIMARY KEY, repetitions INTEGER NOT NULL, interval_days INTEGER NOT NULL, ease REAL NOT NULL, due_ms INTEGER NOT NULL, last_review_ms INTEGER NOT NULL, first_learned_ms INTEGER NOT NULL, lapses INTEGER NOT NULL)',
          );
          await database.execute(
            'CREATE TABLE events (id INTEGER PRIMARY KEY AUTOINCREMENT, word_id INTEGER NOT NULL, kind TEXT NOT NULL, quality INTEGER NOT NULL, duration_ms INTEGER NOT NULL, ended_ms INTEGER NOT NULL)',
          );
          await database.execute(
            'CREATE TABLE signins (day TEXT PRIMARY KEY, signed_ms INTEGER NOT NULL)',
          );
          await database.execute(
            'CREATE TABLE settings (key TEXT PRIMARY KEY, value TEXT NOT NULL)',
          );
          await database.execute(
            'CREATE TABLE users (id INTEGER PRIMARY KEY, nickname TEXT NOT NULL UNIQUE, password_hash TEXT NOT NULL, salt TEXT NOT NULL, created_ms INTEGER NOT NULL)',
          );
          await database.execute(
            'CREATE INDEX idx_words_book ON words(book_code)',
          );
          await database.execute(
            'CREATE INDEX idx_progress_due ON progress(due_ms)',
          );
          await database.execute(
            'CREATE INDEX idx_events_kind ON events(kind)',
          );
        },
      ),
    );
    final loader = _assetLoader ?? (String key) => rootBundle.loadString(key);
    await seedWords(db, loader);
  }

  Future<void> close() => db.close();
}

class WordRepository {
  WordRepository(this.appDb);
  final AppDatabase appDb;
  Database get db => appDb.db;

  Future<List<Word>> wordsForBook(String bookCode) async {
    final rows = await db.query(
      'words',
      where: 'book_code = ?',
      whereArgs: [bookCode],
      orderBy: 'id ASC',
    );
    return rows.map(_wordFromRow).toList();
  }

  Future<Map<int, WordProgress>> progressMap() async {
    final rows = await db.query('progress');
    return {
      for (final row in rows) row['word_id'] as int: _progressFromRow(row),
    };
  }

  Future<List<Word>> dueWords(String bookCode, DateTime now) async {
    final progress = await progressMap();
    final words = await wordsForBook(bookCode);
    return sortDueWords(words, progress, now.millisecondsSinceEpoch);
  }

  Future<List<Word>> newWords(String bookCode, {int limit = 10}) async {
    final rows = await db.rawQuery(
      'SELECT w.* FROM words w LEFT JOIN progress p ON p.word_id = w.id WHERE w.book_code = ? AND p.word_id IS NULL ORDER BY w.id ASC LIMIT ?',
      [bookCode, limit],
    );
    return rows.map(_wordFromRow).toList();
  }

  Future<WordProgress> recordReview({
    required int wordId,
    required int quality,
    required int durationMs,
    required String kind,
    DateTime? now,
  }) async {
    if (kind != 'learn' && kind != 'review') {
      throw ArgumentError.value(kind, 'kind', '仅为 learn 或 review');
    }
    final at = now ?? DateTime.now();
    return db.transaction((txn) async {
      final rows = await txn.query(
        'progress',
        where: 'word_id = ?',
        whereArgs: [wordId],
      );
      final before = rows.isEmpty
          ? WordProgress(wordId: wordId)
          : _progressFromRow(rows.first);
      final next = applySm2(before, quality, now: at);
      final values = <String, Object?>{
        'repetitions': next.repetitions,
        'interval_days': next.intervalDays,
        'ease': next.ease,
        'due_ms': next.dueMs,
        'last_review_ms': next.lastReviewMs,
        'first_learned_ms': next.firstLearnedMs,
        'lapses': next.lapses,
      };
      if (rows.isEmpty) {
        await txn.insert('progress', {'word_id': wordId, ...values});
      } else {
        await txn.update(
          'progress',
          values,
          where: 'word_id = ?',
          whereArgs: [wordId],
        );
      }
      await txn.insert('events', {
        'word_id': wordId,
        'kind': kind,
        'quality': quality,
        'duration_ms': durationMs < 0 ? 0 : durationMs,
        'ended_ms': at.millisecondsSinceEpoch,
      });
      return next;
    });
  }

  Future<StudyStats> stats() async {
    final learned = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM progress'),
    )!;
    final rows = await db.query('events');
    final events = rows
        .map(
          (r) => ReviewEvent(
            wordId: r['word_id'] as int,
            kind: r['kind'] as String,
            quality: r['quality'] as int,
            durationMs: r['duration_ms'] as int,
            endedMs: r['ended_ms'] as int,
          ),
        )
        .toList();
    return summarizeEvents(events, learned);
  }

  Future<AuthUser> loginOrCreate({
    required String nickname,
    required String password,
    DateTime? now,
  }) async {
    final name = nickname.trim();
    if (name.isEmpty) throw const AuthException('请输入昵称');
    if (password.length < 4) throw const AuthException('密码至少需要 4 位');
    final rows = await db.query(
      'users',
      where: 'nickname = ?',
      whereArgs: [name],
    );
    if (rows.isNotEmpty) {
      final row = rows.first;
      final salt = row['salt'] as String;
      final expected = row['password_hash'] as String;
      final actual = sha256.convert(utf8.encode('$salt:$password')).toString();
      if (!_safeEquals(actual, expected)) {
        throw const AuthException('密码不正确，请重新输入');
      }
      return AuthUser(id: row['id'] as int, nickname: name);
    }
    final random = Random.secure();
    final salt =
        base64UrlEncode(List<int>.generate(18, (_) => random.nextInt(256)));
    final hash = sha256.convert(utf8.encode('$salt:$password')).toString();
    final at = (now ?? DateTime.now()).millisecondsSinceEpoch;
    await db.insert(
        'users',
        {
          'id': 1,
          'nickname': name,
          'password_hash': hash,
          'salt': salt,
          'created_ms': at,
        },
        conflictAlgorithm: ConflictAlgorithm.abort);
    return AuthUser(id: 1, nickname: name);
  }

  Future<AuthUser?> currentUser() async {
    final rows = await db.query('users', limit: 1);
    if (rows.isEmpty) return null;
    return AuthUser(
        id: rows.first['id'] as int,
        nickname: rows.first['nickname'] as String);
  }

  Future<SignResult> signIn(DateTime now) async {
    final day = dayKey(now);
    final existing =
        await db.query('signins', where: 'day = ?', whereArgs: [day]);
    final already = existing.isNotEmpty;
    if (!already) {
      await db.insert(
          'signins',
          {
            'day': day,
            'signed_ms': now.millisecondsSinceEpoch,
          },
          conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    final rows = await db.query('signins', columns: ['day']);
    final streak = calcStreak(rows.map((r) => r['day'] as String).toSet(), now);
    return SignResult(alreadySigned: already, streak: streak);
  }

  Future<bool> signedToday(DateTime now) async {
    final rows = await db.query(
      'signins',
      where: 'day = ?',
      whereArgs: [dayKey(now)],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<int> currentStreak(DateTime now) async {
    final rows = await db.query('signins', columns: ['day']);
    return calcStreak(rows.map((r) => r['day'] as String).toSet(), now);
  }

  Future<String> setting(String key, String fallback) async {
    final rows = await db.query('settings',
        where: 'key = ?', whereArgs: [key], limit: 1);
    return rows.isEmpty ? fallback : rows.first['value'] as String;
  }

  Future<void> saveSetting(String key, String value) async {
    await db.insert('settings', {'key': key, 'value': value},
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> resetProgress() async {
    await db.transaction((txn) async {
      await txn.delete('events');
      await txn.delete('progress');
    });
  }

  static Word _wordFromRow(Map<String, Object?> row) => Word(
        id: row['id'] as int,
        bookCode: row['book_code'] as String,
        word: row['word'] as String,
        phonetic: row['phonetic'] as String,
        definition: row['definition'] as String,
        example: row['example'] as String,
      );

  static WordProgress _progressFromRow(Map<String, Object?> row) =>
      WordProgress(
        wordId: row['word_id'] as int,
        repetitions: row['repetitions'] as int,
        intervalDays: row['interval_days'] as int,
        ease: (row['ease'] as num).toDouble(),
        dueMs: row['due_ms'] as int,
        lastReviewMs: row['last_review_ms'] as int,
        firstLearnedMs: row['first_learned_ms'] as int,
        lapses: row['lapses'] as int,
      );

  static bool _safeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }
}
