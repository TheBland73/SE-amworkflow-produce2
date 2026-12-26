/// 签到服务：组合 SignDao 写入与 StreakCalculator 连续天数计算。
///
/// 主界面签到按钮与统计模块共用同一套口径：签到写入走 [SignDao.signToday]，
/// 连续天数统一由 [StreakCalculator.compute] 提供，不在界面内重复实现。
library;

import 'package:sqflite/sqflite.dart';

import '../core/app_error.dart';
import '../data/dao/sign_dao.dart';
import '../domain/streak_calculator.dart';

/// 签到操作结果：包含是否重复签到、自然日键与最新连续天数。
class SignServiceResult {
  const SignServiceResult({
    required this.success,
    required this.alreadySigned,
    required this.day,
    required this.streak,
    this.errorCode,
    this.message,
  });

  final bool success;
  final bool alreadySigned;
  final String day;
  final StreakResult streak;
  final String? errorCode;
  final String? message;

  Map<String, Object?> toMap() => <String, Object?>{
        'success': success,
        'alreadySigned': alreadySigned,
        'day': day,
        'streak': streak.toMap(),
        if (errorCode != null) 'errorCode': errorCode,
        if (message != null) 'message': message,
      };

  @override
  String toString() => 'SignServiceResult(${toMap()})';
}

class SignService {
  SignService._();

  /// 今日签到：同一天重复调用返回 `alreadySigned: true`，不新增记录。
  static Future<SignServiceResult> signToday(
    DatabaseExecutor db,
    DateTime now,
  ) async {
    final SignResult result = await SignDao.signToday(db, now);
    final StreakResult streak = await getStreak(db, now);
    return SignServiceResult(
      success: result.success,
      alreadySigned: result.alreadySigned,
      day: result.day,
      streak: streak,
      errorCode: result.alreadySigned
          ? ErrorCodes.alreadySigned
          : result.errorCode,
      message: result.message,
    );
  }

  /// 只读查询当前连续签到情况，不写入任何签到记录。
  static Future<StreakResult> getStreak(
    DatabaseExecutor db,
    DateTime now,
  ) async {
    final List<DateTime> dates = await SignDao.getSignDates(db);
    return StreakCalculator.compute(dates, now);
  }
}
