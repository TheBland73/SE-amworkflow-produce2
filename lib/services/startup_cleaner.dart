/// 启动时悬挂会话清理服务。
///
/// 对 `ended_at IS NULL` 的会话：若 `now - started_at > 2 小时`，按
/// `started_at + 2 小时` 补写 `ended_at`；否则保持未结束且不计入累计时长。
library;

import 'package:sqflite/sqflite.dart';

import '../core/app_error.dart';
import '../core/app_logger.dart';
import '../core/constants.dart';
import '../data/app_database.dart';

class StartupCleaner {
  StartupCleaner._();

  /// 返回本次补写结束的会话数量。
  static Future<int> cleanupSessions(
    DatabaseExecutor db,
    DateTime now,
  ) async {
    final rows = await db.query(
      'study_session',
      columns: <String>['id', 'started_at'],
      where: 'ended_at IS NULL',
    );
    var cleaned = 0;
    for (final row in rows) {
      final id = (row['id'] as num?)?.toInt();
      final startedAt = parseDbDateTime(row['started_at']);
      if (id == null || startedAt == null) {
        continue;
      }
      final elapsedSec = now.difference(startedAt).inSeconds;
      if (elapsedSec > AppConstants.maxSessionDurationSec) {
        final cappedEnd = startedAt.add(AppConstants.maxSessionDuration);
        await db.update(
          'study_session',
          <String, Object?>{'ended_at': cappedEnd.millisecondsSinceEpoch},
          where: 'id = ? AND ended_at IS NULL',
          whereArgs: <Object?>[id],
        );
        cleaned++;
        AppLogger.info(
          '${ErrorCodes.danglingSession}: sessionId=$id 超过 2 小时，'
          '补写 ended_at=${cappedEnd.toIso8601String()}',
        );
      } else {
        AppLogger.debug(
          '${ErrorCodes.danglingSession}: sessionId=$id 未超过 2 小时，保留悬挂状态',
        );
      }
    }
    return cleaned;
  }
}
