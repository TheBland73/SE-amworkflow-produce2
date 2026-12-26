/// SQLite 数据库初始化、建表与时间解析工具。
library;

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../core/constants.dart';

/// 兼容旧版 sqflite_common_ffi 的 `openDatabase(path, factory: ...)` 调用方式，
/// 以便测试与数据访问层统一从本模块打开数据库。
Future<Database> openDatabase(
  String path, {
  DatabaseFactory? factory,
  int? version,
  OnDatabaseConfigureFn? onConfigure,
  OnDatabaseCreateFn? onCreate,
  OnDatabaseVersionChangeFn? onUpgrade,
  OnDatabaseVersionChangeFn? onDowngrade,
  OnDatabaseOpenFn? onOpen,
  bool? readOnly = false,
  bool? singleInstance = true,
  OpenDatabaseOptions? options,
}) {
  final effectiveOptions = options ??
      OpenDatabaseOptions(
        version: version,
        onConfigure: onConfigure,
        onCreate: onCreate,
        onUpgrade: onUpgrade,
        onDowngrade: onDowngrade,
        onOpen: onOpen,
        readOnly: readOnly ?? false,
        singleInstance: singleInstance ?? true,
      );
  return (factory ?? databaseFactory).openDatabase(
    path,
    options: effectiveOptions,
  );
}

/// 应用本地数据库单例。
class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();

  static const String databaseName = 'beibei_word.db';

  Database? _database;

  Future<Database> get database async {
    final existing = _database;
    if (existing != null) {
      return existing;
    }
    final opened = await _open();
    _database = opened;
    return opened;
  }

  Future<Database> _open() async {
    final directory = await getDatabasesPath();
    final path = p.join(directory, databaseName);
    return openDatabase(
      path,
      version: AppConstants.schemaVersion,
      onConfigure: _onConfigure,
      onCreate: _onCreate,
    );
  }

  static Future<void> _onConfigure(Database db) async {
    await db.execute('PRAGMA foreign_keys = ON');
  }

  static Future<void> _onCreate(Database db, int version) async {
    await createSchema(db);
  }

  /// 供测试或外部注入数据库实例使用。
  void attachForTesting(Database db) {
    _database = db;
  }

  Future<void> close() async {
    final existing = _database;
    _database = null;
    if (existing != null) {
      await existing.close();
    }
  }
}

/// 建表 + 索引 + 默认元数据。幂等，可在内存测试库上直接调用。
Future<void> createSchema(DatabaseExecutor db) async {
  const statements = <String>[
    '''
    CREATE TABLE IF NOT EXISTS app_meta (
      key TEXT PRIMARY KEY,
      value TEXT
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS book (
      book_id TEXT PRIMARY KEY,
      book_name TEXT NOT NULL,
      level TEXT NOT NULL,
      version TEXT NOT NULL,
      word_count INTEGER NOT NULL DEFAULT 0
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS word (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      book_id TEXT NOT NULL,
      word TEXT NOT NULL,
      phonetic TEXT NOT NULL DEFAULT '',
      meaning TEXT NOT NULL,
      sentence TEXT NOT NULL DEFAULT '',
      UNIQUE(book_id, word),
      FOREIGN KEY(book_id) REFERENCES book(book_id) ON DELETE CASCADE
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS study_word (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      word_id INTEGER,
      book_id TEXT,
      word TEXT,
      status TEXT NOT NULL DEFAULT 'NEW',
      ease_factor REAL NOT NULL DEFAULT 2.5,
      repetitions INTEGER NOT NULL DEFAULT 0,
      interval_days INTEGER NOT NULL DEFAULT 0,
      last_reviewed_at INTEGER,
      next_review_at INTEGER,
      learned_at INTEGER,
      UNIQUE(word_id)
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS review_log (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      word_id INTEGER NOT NULL,
      grade INTEGER NOT NULL,
      ease_factor REAL NOT NULL DEFAULT 2.5,
      repetitions INTEGER NOT NULL DEFAULT 0,
      interval_days INTEGER NOT NULL DEFAULT 0,
      reviewed_at INTEGER NOT NULL,
      next_review_at INTEGER,
      created_at INTEGER
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS study_event (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      word_id INTEGER,
      session_id INTEGER,
      event_type TEXT NOT NULL DEFAULT 'STUDY_COMPLETED',
      event TEXT,
      occurred_at INTEGER,
      created_at INTEGER
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS study_session (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      started_at INTEGER NOT NULL,
      ended_at INTEGER
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS sign_record (
      day TEXT PRIMARY KEY,
      signed_at INTEGER NOT NULL
    )
    ''',
    '''
    CREATE TABLE IF NOT EXISTS user_pref (
      key TEXT PRIMARY KEY,
      value TEXT
    )
    ''',
    'CREATE INDEX IF NOT EXISTS idx_word_book ON word(book_id)',
    'CREATE INDEX IF NOT EXISTS idx_study_next_review ON study_word(next_review_at)',
    'CREATE INDEX IF NOT EXISTS idx_study_word_id ON study_word(word_id)',
    'CREATE INDEX IF NOT EXISTS idx_review_word ON review_log(word_id)',
    'CREATE INDEX IF NOT EXISTS idx_event_word ON study_event(word_id)',
  ];
  for (final sql in statements) {
    await db.execute(sql.trim());
  }

  final defaults = <String, String>{
    AppConstants.keySchemaVersion: '${AppConstants.schemaVersion}',
    AppConstants.keySeedImported: '0',
    AppConstants.keyCurrentBook: AppConstants.bookCet4,
    AppConstants.keyDailyGoal: '${AppConstants.defaultDailyGoal}',
    AppConstants.keyShowPhonetic: '1',
    AppConstants.keyDarkMode: '0',
  };
  for (final entry in defaults.entries) {
    await db.rawInsert(
      'INSERT OR IGNORE INTO app_meta(key, value) VALUES(?, ?)',
      <Object?>[entry.key, entry.value],
    );
  }
}

/// 把数据库中的时间值（UTC 毫秒整数或 ISO 字符串）解析为 [DateTime]。
DateTime? parseDbDateTime(Object? value) => parseDateTimeValue(value);

/// 把 [DateTime] 转为 UTC 毫秒整数落库。
int toDbMillis(DateTime value) => value.millisecondsSinceEpoch;

/// 本地自然日键 `yyyy-MM-dd`。
String localDayKey(DateTime value) {
  final year = value.year.toString().padLeft(4, '0');
  final month = value.month.toString().padLeft(2, '0');
  final day = value.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}
