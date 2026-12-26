/// 学习会话表 DAO：开始/结束会话与悬挂会话查询。
library;

import 'package:sqflite/sqflite.dart';

import '../../core/app_error.dart';
import '../../core/app_logger.dart';
import '../../core/constants.dart';
import '../app_database.dart';
import '../models/study_session.dart';

class SessionResult {
  const SessionResult({
    required this.success,
    this.errorCode,
    this.message,
    this.durationSec = 0,
  });

  factory SessionResult.ok(int durationSec) => SessionResult(
        success: true,
        durationSec: durationSec,
      );

  factory SessionResult.fail(String errorCode, [String? message]) =>
      SessionResult(
        success: false,
        errorCode: errorCode,
        message: message ?? ErrorCodes.messageOf(errorCode),
      );

  final bool success;
  final String? errorCode;
  final String? message;
  final int durationSec;
}

class SessionDao {
  SessionDao._();

  /// 开始一次学习会话，返回 sessionId。
  static Future<int> startSession(
    DatabaseExecutor db,
    DateTime startedAt,
  ) async {
    return db.insert('study_session', <String, Object?>{
      'started_at': startedAt.millisecondsSinceEpoch,
      'ended_at': null,
    });
  }

  /// 结束会话并写入 ended_at；会话不存在时返回 `E_SESSION_NOT_FOUND`。
  static Future<SessionResult> endSession(
    DatabaseExecutor db,
    int sessionId,
    DateTime endedAt,
  ) async {
    final rows = await db.query(
      'study_session',
      where: 'id = ?',
      whereArgs: <Object?>[sessionId],
      limit: 1,
    );
    if (rows.isEmpty) {
      AppLogger.warn(
        '${ErrorCodes.sessionNotFound}: sessionId=$sessionId not found',
      );
      return SessionResult.fail(
        ErrorCodes.sessionNotFound,
        '会话不存在：$sessionId',
      );
    }
    final startedAt = parseDbDateTime(rows.first['started_at']);
    if (startedAt == null) {
      AppLogger.warn(
        '${ErrorCodes.sessionNotFound}: sessionId=$sessionId started_at invalid',
      );
      return SessionResult.fail(
        ErrorCodes.sessionNotFound,
        '会话开始时间无效：$sessionId',
      );
    }

    final rawSeconds = endedAt.difference(startedAt).inSeconds;
    final durationSec = rawSeconds.clamp(0, AppConstants.maxSessionDurationSec);
    final DateTime effectiveEnd;
    if (rawSeconds > AppConstants.maxSessionDurationSec) {
      effectiveEnd = startedAt.add(AppConstants.maxSessionDuration);
    } else if (rawSeconds < 0) {
      effectiveEnd = startedAt;
    } else {
      effectiveEnd = endedAt;
    }

    await db.update(
      'study_session',
      <String, Object?>{'ended_at': effectiveEnd.millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: <Object?>[sessionId],
    );
    return SessionResult.ok(durationSec);
  }

  static Future<List<StudySession>> listAll(DatabaseExecutor db) async {
    final rows = await db.query('study_session', orderBy: 'started_at ASC, id ASC');
    return rows.map(StudySession.fromMap).toList(growable: false);
  }

  /// 查询所有 `ended_at IS NULL` 的悬挂会话。
  static Future<List<StudySession>> listDangling(DatabaseExecutor db) async {
    final rows = await db.query(
      'study_session',
      where: 'ended_at IS NULL',
      orderBy: 'started_at ASC, id ASC',
    );
    return rows.map(StudySession.fromMap).toList(growable: false);
  }

  static Future<StudySession?> getById(
    DatabaseExecutor db,
    int sessionId,
  ) async {
    final rows = await db.query(
      'study_session',
      where: 'id = ?',
      whereArgs: <Object?>[sessionId],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return StudySession.fromMap(rows.first);
  }
}
