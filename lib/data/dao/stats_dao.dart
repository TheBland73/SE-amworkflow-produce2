/// 统计查询 DAO。
library;

import 'package:sqflite/sqflite.dart';

import '../../core/constants.dart';
import '../app_database.dart';

/// 统计汇总结果，字段口径与 spec 1.4 一致。
class StatsSummary {
  const StatsSummary({
    required this.learnedWordCount,
    required this.reviewedWordCount,
    required this.totalStudyWordCount,
    required this.totalStudyDurationSec,
  });

  const StatsSummary.zero()
      : learnedWordCount = 0,
        reviewedWordCount = 0,
        totalStudyWordCount = 0,
        totalStudyDurationSec = 0;

  /// 已学词条数：study_word 中 repetitions > 0 的去重词条数。
  final int learnedWordCount;

  /// 已复习单词数：review_log 中去重 word_id 数量。
  final int reviewedWordCount;

  /// 累计背单词数：study_event 中「学习完成」事件条数。
  final int totalStudyWordCount;

  /// 累计背单词时长（秒）：已结束会话时长之和，悬挂会话不参与。
  final int totalStudyDurationSec;

  Map<String, Object?> toMap() => <String, Object?>{
        'learnedWordCount': learnedWordCount,
        'reviewedWordCount': reviewedWordCount,
        'totalStudyWordCount': totalStudyWordCount,
        'totalStudyDurationSec': totalStudyDurationSec,
      };

  @override
  String toString() => 'StatsSummary(${toMap()})';
}

class StatsDao {
  StatsDao._();

  static Future<StatsSummary> querySummary([DatabaseExecutor? db]) async {
    final database = db ?? await AppDatabase.instance.database;

    final learnedRows = await database.rawQuery('''
      SELECT COUNT(*) AS c FROM (
        SELECT CASE
                 WHEN word_id IS NOT NULL THEN 'id:' || word_id
                 ELSE 'w:' || IFNULL(book_id, '') || ':' || IFNULL(word, '')
               END AS k
        FROM study_word
        WHERE repetitions > 0
        GROUP BY k
      )
    ''');
    final reviewedRows = await database.rawQuery(
      'SELECT COUNT(DISTINCT word_id) AS c FROM review_log',
    );
    final eventRows = await database.rawQuery(
      '''
      SELECT COUNT(*) AS c FROM study_event
      WHERE event_type IN (?, ?) OR event IN (?, ?)
      ''',
      <Object?>[
        AppConstants.eventStudyCompleted,
        AppConstants.eventDone,
        AppConstants.eventStudyCompleted,
        AppConstants.eventDone,
      ],
    );

    final sessionRows = await database.query(
      'study_session',
      columns: <String>['started_at', 'ended_at'],
      where: 'ended_at IS NOT NULL',
    );
    var totalDurationSec = 0;
    for (final row in sessionRows) {
      final startedAt = parseDbDateTime(row['started_at']);
      final endedAt = parseDbDateTime(row['ended_at']);
      if (startedAt == null || endedAt == null) {
        continue;
      }
      var seconds = endedAt.difference(startedAt).inSeconds;
      if (seconds < 0) {
        seconds = 0;
      }
      if (seconds > AppConstants.maxSessionDurationSec) {
        seconds = AppConstants.maxSessionDurationSec;
      }
      totalDurationSec += seconds;
    }

    return StatsSummary(
      learnedWordCount: _count(learnedRows),
      reviewedWordCount: _count(reviewedRows),
      totalStudyWordCount: _count(eventRows),
      totalStudyDurationSec: totalDurationSec,
    );
  }

  static int _count(List<Map<String, Object?>> rows) {
    if (rows.isEmpty) {
      return 0;
    }
    return (rows.first['c'] as num?)?.toInt() ?? 0;
  }
}
