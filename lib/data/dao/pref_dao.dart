/// 用户偏好与 app_meta 设置 DAO。
library;

import 'package:sqflite/sqflite.dart';

import '../../core/app_error.dart';
import '../../core/constants.dart';

class PrefDao {
  PrefDao._();

  // ---------------------------------------------------------------------------
  // app_meta 基础读写
  // ---------------------------------------------------------------------------

  static Future<String?> getMeta(DatabaseExecutor db, String key) async {
    final rows = await db.query(
      'app_meta',
      columns: <String>['value'],
      where: 'key = ?',
      whereArgs: <Object?>[key],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return rows.first['value'] as String?;
  }

  static Future<void> setMeta(
    DatabaseExecutor db,
    String key,
    String value,
  ) async {
    await db.insert(
      'app_meta',
      <String, Object?>{'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // ---------------------------------------------------------------------------
  // 数据库元信息
  // ---------------------------------------------------------------------------

  static Future<bool> isSeedImported(DatabaseExecutor db) async {
    return await getMeta(db, AppConstants.keySeedImported) == '1';
  }

  static Future<void> setSeedImported(
    DatabaseExecutor db, {
    required bool imported,
  }) async {
    await setMeta(db, AppConstants.keySeedImported, imported ? '1' : '0');
  }

  static Future<int> getSchemaVersion(DatabaseExecutor db) async {
    final raw = await getMeta(db, AppConstants.keySchemaVersion);
    return int.tryParse(raw ?? '') ?? 0;
  }

  static Future<void> setSchemaVersion(DatabaseExecutor db, int version) async {
    await setMeta(db, AppConstants.keySchemaVersion, '$version');
  }

  // ---------------------------------------------------------------------------
  // 词书选择
  // ---------------------------------------------------------------------------

  static Future<AppResult> setCurrentBook(
    DatabaseExecutor db,
    String bookId,
  ) async {
    var valid = AppConstants.bookIds.contains(bookId);
    if (!valid) {
      final rows = await db.query(
        'book',
        columns: <String>['book_id'],
        where: 'book_id = ?',
        whereArgs: <Object?>[bookId],
        limit: 1,
      );
      valid = rows.isNotEmpty;
    }
    if (!valid) {
      return AppResult.fail(ErrorCodes.bookNotFound, '词书不存在：$bookId');
    }
    await setMeta(db, AppConstants.keyCurrentBook, bookId);
    return AppResult.ok();
  }

  static Future<String> getCurrentBook(DatabaseExecutor db) async {
    final value = await getMeta(db, AppConstants.keyCurrentBook);
    if (value != null && value.isNotEmpty) {
      return value;
    }
    return AppConstants.bookCet4;
  }

  // ---------------------------------------------------------------------------
  // 每日学习目标
  // ---------------------------------------------------------------------------

  static Future<AppResult> setDailyGoal(
    DatabaseExecutor db,
    int dailyGoal,
  ) async {
    if (dailyGoal < AppConstants.minDailyGoal ||
        dailyGoal > AppConstants.maxDailyGoal) {
      return AppResult.fail(
        ErrorCodes.invalidDailyGoal,
        '每日学习目标需在 ${AppConstants.minDailyGoal}~'
            '${AppConstants.maxDailyGoal} 之间',
      );
    }
    await setMeta(db, AppConstants.keyDailyGoal, '$dailyGoal');
    return AppResult.ok();
  }

  static Future<int> getDailyGoal(DatabaseExecutor db) async {
    final raw = await getMeta(db, AppConstants.keyDailyGoal);
    final parsed = int.tryParse(raw ?? '');
    if (parsed == null ||
        parsed < AppConstants.minDailyGoal ||
        parsed > AppConstants.maxDailyGoal) {
      return AppConstants.defaultDailyGoal;
    }
    return parsed;
  }

  // ---------------------------------------------------------------------------
  // 登录信息：昵称、头像
  // ---------------------------------------------------------------------------

  static Future<AppResult> setNickname(
    DatabaseExecutor db,
    String nickname,
  ) async {
    final trimmed = nickname.trim();
    if (trimmed.isEmpty) {
      return AppResult.fail(ErrorCodes.emptyNickname, '昵称不能为空');
    }
    if (trimmed.length > AppConstants.maxNicknameLength) {
      return AppResult.fail(
        ErrorCodes.nicknameTooLong,
        '昵称长度不能超过 ${AppConstants.maxNicknameLength} 个字符',
      );
    }
    await _setUserPref(db, AppConstants.keyNickname, trimmed);
    return AppResult.ok();
  }

  static Future<String> getNickname(DatabaseExecutor db) async {
    return await _getUserPref(db, AppConstants.keyNickname) ?? '';
  }

  static Future<AppResult> setAvatarId(
    DatabaseExecutor db,
    String avatarId,
  ) async {
    if (!AppConstants.avatarIds.contains(avatarId)) {
      return AppResult.fail(ErrorCodes.assetParse, '头像编号无效：$avatarId');
    }
    await _setUserPref(db, AppConstants.keyAvatarId, avatarId);
    return AppResult.ok();
  }

  static Future<String> getAvatarId(DatabaseExecutor db) async {
    return await _getUserPref(db, AppConstants.keyAvatarId) ?? '1';
  }

  // ---------------------------------------------------------------------------
  // 显示偏好
  // ---------------------------------------------------------------------------

  static Future<void> setShowPhonetic(
    DatabaseExecutor db, {
    required bool enabled,
  }) async {
    await _setUserPref(db, AppConstants.keyShowPhonetic, enabled ? '1' : '0');
  }

  static Future<bool> getShowPhonetic(DatabaseExecutor db) async {
    final raw = await _getUserPref(db, AppConstants.keyShowPhonetic);
    return raw == null ? true : raw == '1';
  }

  static Future<void> setDarkMode(
    DatabaseExecutor db, {
    required bool enabled,
  }) async {
    await _setUserPref(db, AppConstants.keyDarkMode, enabled ? '1' : '0');
  }

  static Future<bool> getDarkMode(DatabaseExecutor db) async {
    final raw = await _getUserPref(db, AppConstants.keyDarkMode);
    return raw == '1';
  }

  // ---------------------------------------------------------------------------
  // 今日单词游标
  // ---------------------------------------------------------------------------

  static Future<void> setLastDailyWord(
    DatabaseExecutor db, {
    required String date,
    required int wordId,
  }) async {
    await setMeta(db, AppConstants.keyLastDailyWordDate, date);
    await setMeta(db, AppConstants.keyLastDailyWordId, '$wordId');
  }

  static Future<int?> getLastDailyWordId(DatabaseExecutor db) async {
    final raw = await getMeta(db, AppConstants.keyLastDailyWordId);
    return int.tryParse(raw ?? '');
  }

  static Future<String?> getLastDailyWordDate(DatabaseExecutor db) async {
    return getMeta(db, AppConstants.keyLastDailyWordDate);
  }

  // ---------------------------------------------------------------------------
  // user_pref 基础读写
  // ---------------------------------------------------------------------------

  static Future<String?> _getUserPref(DatabaseExecutor db, String key) async {
    final rows = await db.query(
      'user_pref',
      columns: <String>['value'],
      where: 'key = ?',
      whereArgs: <Object?>[key],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return rows.first['value'] as String?;
  }

  static Future<void> _setUserPref(
    DatabaseExecutor db,
    String key,
    String value,
  ) async {
    await db.insert(
      'user_pref',
      <String, Object?>{'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
