/// 签到记录表 DAO：按本地自然日唯一写入。
library;

import 'package:sqflite/sqflite.dart';

import '../../core/app_error.dart';
import '../../core/app_logger.dart';
import '../app_database.dart';
import '../models/sign_record.dart';

class SignResult {
  const SignResult({
    required this.success,
    required this.alreadySigned,
    required this.day,
    this.errorCode,
    this.message,
  });

  final bool success;
  final bool alreadySigned;
  final String day;
  final String? errorCode;
  final String? message;
}

class SignDao {
  SignDao._();

  /// 今日签到：同自然日已存在记录时返回 `alreadySigned: true` 且不新增记录。
  static Future<SignResult> signToday(
    DatabaseExecutor db,
    DateTime now,
  ) async {
    final day = localDayKey(now);
    final existing = await db.query(
      'sign_record',
      where: 'day = ?',
      whereArgs: <Object?>[day],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      AppLogger.info('${ErrorCodes.alreadySigned}: day=$day');
      return SignResult(
        success: true,
        alreadySigned: true,
        day: day,
        errorCode: ErrorCodes.alreadySigned,
        message: ErrorCodes.messageOf(ErrorCodes.alreadySigned),
      );
    }
    await db.insert(
      'sign_record',
      <String, Object?>{
        'day': day,
        'signed_at': now.millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
    return SignResult(success: true, alreadySigned: false, day: day);
  }

  static Future<List<SignRecord>> listAll(DatabaseExecutor db) async {
    final rows = await db.query('sign_record', orderBy: 'day ASC');
    return rows.map(SignRecord.fromMap).toList(growable: false);
  }

  /// 历史签到自然日列表，供 StreakCalculator.compute 使用。
  static Future<List<DateTime>> getSignDates(DatabaseExecutor db) async {
    final records = await listAll(db);
    final dates = <DateTime>[];
    for (final record in records) {
      final parsed = DateTime.tryParse(record.day);
      if (parsed != null) {
        dates.add(DateTime(parsed.year, parsed.month, parsed.day));
      }
    }
    return dates;
  }

  static Future<bool> isSignedOn(
    DatabaseExecutor db,
    DateTime day,
  ) async {
    final key = localDayKey(day);
    final rows = await db.query(
      'sign_record',
      columns: <String>['day'],
      where: 'day = ?',
      whereArgs: <Object?>[key],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  static Future<int> countAll(DatabaseExecutor db) async {
    final rows = await db.rawQuery('SELECT COUNT(*) AS c FROM sign_record');
    return (rows.first['c'] as num?)?.toInt() ?? 0;
  }
}
