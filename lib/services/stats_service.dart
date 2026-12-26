/// 统计聚合服务：把 DAO 查询结果映射为服务层统计视图。
///
/// 数据口径唯一来源为 [StatsDao.querySummary]；widgets 与 pages 只依赖本服务，
/// 不直接 import DAO，保证 `pages → services → domain/data` 的依赖方向。
library;

import 'package:sqflite/sqflite.dart';

import '../data/dao/stats_dao.dart';

/// 统计面板使用的服务层统计快照，字段口径与 spec 1.4 一致。
class StatsSnapshot {
  const StatsSnapshot({
    required this.learnedWordCount,
    required this.reviewedWordCount,
    required this.totalStudyWordCount,
    required this.totalStudyDurationSec,
  });

  const StatsSnapshot.zero()
      : learnedWordCount = 0,
        reviewedWordCount = 0,
        totalStudyWordCount = 0,
        totalStudyDurationSec = 0;

  /// 已学词条数：`study_word` 中 `repetitions > 0` 的去重词条数。
  final int learnedWordCount;

  /// 已复习单词数：`review_log` 中去重 `word_id` 数量。
  final int reviewedWordCount;

  /// 累计背单词数：`study_event` 中「学习完成」事件条数。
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
  String toString() => 'StatsSnapshot(${toMap()})';
}

/// 统计查询服务。
class StatsService {
  StatsService._();

  /// 查询统计汇总：直接委托 [StatsDao.querySummary]，保持单一统计口径。
  static Future<StatsSnapshot> getSummary([DatabaseExecutor? db]) async {
    final StatsSummary summary = await StatsDao.querySummary(db);
    return StatsSnapshot(
      learnedWordCount: summary.learnedWordCount,
      reviewedWordCount: summary.reviewedWordCount,
      totalStudyWordCount: summary.totalStudyWordCount,
      totalStudyDurationSec: summary.totalStudyDurationSec,
    );
  }
}
