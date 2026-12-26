/// 学习/复习取词服务：每日目标扣减、状态过滤与复习队列排序。
library;

import 'package:sqflite/sqflite.dart';

import '../core/constants.dart';
import '../data/dao/pref_dao.dart';
import '../data/dao/study_dao.dart';
import '../data/dao/word_dao.dart';
import '../data/models/study_word.dart';
import '../data/models/word.dart';

/// 学习/复习队列中的词条视图：同时携带词条内容与学习记录主键。
class WordItem {
  const WordItem({
    required this.word,
    this.wordId,
    this.status,
  });

  /// 词条内容。
  final Word word;

  /// `word.id`；学习记录与日志均以该主键关联。
  final int? wordId;

  /// 当前学习状态（缺省视为 NEW）。
  final String? status;
}

/// 今日学习进度：每日目标与今日已完成的学习事件数。
class DailyProgress {
  const DailyProgress({
    required this.dailyGoal,
    required this.studiedToday,
  });

  final int dailyGoal;
  final int studiedToday;

  int get remaining {
    final int left = dailyGoal - studiedToday;
    return left < 0 ? 0 : left;
  }

  Map<String, Object?> toMap() => <String, Object?>{
        'dailyGoal': dailyGoal,
        'studiedToday': studiedToday,
      };

  @override
  String toString() => 'DailyProgress(${toMap()})';
}

class WordPicker {
  WordPicker._();

  /// 读取当前词书的今日学习进度。
  static Future<DailyProgress> getDailyProgress(
    DatabaseExecutor db,
    DateTime now, {
    String? bookId,
  }) async {
    final String effectiveBookId =
        bookId ?? await PrefDao.getCurrentBook(db);
    final int dailyGoal = await PrefDao.getDailyGoal(db);
    final int studiedToday = await countTodayStudyEvents(
      db,
      now,
      bookId: effectiveBookId,
    );
    return DailyProgress(
      dailyGoal: dailyGoal,
      studiedToday: studiedToday,
    );
  }

  /// 学习队列：当前词书中状态为 NEW / LEARNING 且未超过每日目标的词条。
  ///
  /// 从未写入 `study_word` 的词条视为 NEW；已存在记录状态非 NEW/LEARNING
  /// （REVIEWING / MASTERED）的词条不进入学习队列。剩余名额按
  /// `dailyGoal - 今日学习事件数` 计算。
  static Future<List<WordItem>> pickStudyQueue(
    DatabaseExecutor db, {
    required DateTime now,
    String? bookId,
  }) async {
    final String effectiveBookId =
        bookId ?? await PrefDao.getCurrentBook(db);
    final DailyProgress progress = await getDailyProgress(
      db,
      now,
      bookId: effectiveBookId,
    );
    final int remaining = progress.remaining;
    if (remaining <= 0) {
      return const <WordItem>[];
    }

    final List<Map<String, Object?>> rows = await db.rawQuery(
      '''
      SELECT w.id AS id, w.book_id AS book_id, w.word AS word,
             w.phonetic AS phonetic, w.meaning AS meaning,
             w.sentence AS sentence, sw.status AS status
      FROM word w
      LEFT JOIN study_word sw ON sw.word_id = w.id
      WHERE w.book_id = ?
        AND (sw.word_id IS NULL OR sw.status IN (?, ?))
      ORDER BY w.id ASC
      LIMIT ?
      ''',
      <Object?>[
        effectiveBookId,
        AppConstants.statusNew,
        AppConstants.statusLearning,
        remaining,
      ],
    );
    return rows
        .map((Map<String, Object?> row) => WordItem(
              word: Word.fromMap(row),
              wordId: (row['id'] as num?)?.toInt(),
              status: (row['status'] as String?) ?? AppConstants.statusNew,
            ))
        .toList(growable: false);
  }

  /// 复习队列：当前词书中 `next_review_at <= now` 的已学词条，
  /// 按 `next_review_at` 升序（由 [StudyDao.listDue] 保证）并回填词条内容。
  static Future<List<WordItem>> pickReviewQueue(
    DatabaseExecutor db, {
    required DateTime now,
    String? bookId,
  }) async {
    final String effectiveBookId =
        bookId ?? await PrefDao.getCurrentBook(db);
    final List<StudyWord> due = await StudyDao.listDue(
      db,
      effectiveBookId,
      now,
    );
    final List<WordItem> queue = <WordItem>[];
    for (final StudyWord study in due) {
      final Word? word = await WordDao.getWordById(db, study.wordId);
      if (word == null) {
        continue;
      }
      queue.add(WordItem(
        word: word,
        wordId: study.wordId,
        status: study.status,
      ));
    }
    return List<WordItem>.unmodifiable(queue);
  }

  /// 统计本地自然日 `[dayStart, nextDayStart)` 内的学习完成事件数。
  ///
  /// 传入 [bookId] 时仅统计该词书词条对应的事件（join `word.book_id`）。
  static Future<int> countTodayStudyEvents(
    DatabaseExecutor db,
    DateTime now, {
    String? bookId,
  }) async {
    final DateTime dayStart = DateTime(now.year, now.month, now.day);
    final DateTime nextDayStart =
        DateTime(now.year, now.month, now.day + 1);
    final List<Object?> args = <Object?>[
      dayStart.millisecondsSinceEpoch,
      nextDayStart.millisecondsSinceEpoch,
    ];

    final StringBuffer sql = StringBuffer(
      'SELECT COUNT(*) AS c FROM study_event e',
    );
    if (bookId != null) {
      sql.write(' INNER JOIN word w ON w.id = e.word_id');
    }
    sql.write(
      ' WHERE e.occurred_at >= ? AND e.occurred_at < ?'
      " AND (e.event_type = ? OR e.event = ?)",
    );
    args
      ..add(AppConstants.eventStudyCompleted)
      ..add(AppConstants.eventDone);
    if (bookId != null) {
      sql.write(' AND w.book_id = ?');
      args.add(bookId);
    }

    final List<Map<String, Object?>> rows =
        await db.rawQuery(sql.toString(), args);
    return (rows.first['c'] as num?)?.toInt() ?? 0;
  }
}
