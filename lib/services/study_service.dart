/// 学习/复习作答服务：SM-2 调度、事务落库、状态迁移与会话生命周期。
///
/// 所有写入都集中在 [StudyService.answer] 的单个数据库事务内：
/// `study_word`、`review_log` 与（仅学习入口）`study_event` 原子提交；
/// 评分越界在进入事务前抛出 [ArgumentError]，不产生任何写入。
library;

import 'package:sqflite/sqflite.dart';

import '../core/constants.dart';
import '../data/dao/review_log_dao.dart';
import '../data/dao/session_dao.dart';
import '../data/dao/study_dao.dart';
import '../data/dao/word_dao.dart';
import '../data/models/review_log.dart';
import '../data/models/study_event.dart';
import '../data/models/study_word.dart';
import '../data/models/word.dart';
import '../domain/review_state.dart';
import '../domain/sm2_scheduler.dart';

/// 一次作答的完整结果：成功时携带调度结果、状态与最新学习记录。
class StudyAnswerResult {
  const StudyAnswerResult({
    required this.success,
    this.errorCode,
    this.message,
    this.schedule,
    this.status,
    this.studyWord,
  });

  factory StudyAnswerResult.ok({
    required Sm2Result schedule,
    required String status,
    required StudyWord studyWord,
  }) =>
      StudyAnswerResult(
        success: true,
        schedule: schedule,
        status: status,
        studyWord: studyWord,
      );

  factory StudyAnswerResult.fail(String? errorCode, String message) =>
      StudyAnswerResult(
        success: false,
        errorCode: errorCode,
        message: message,
      );

  final bool success;
  final String? errorCode;
  final String? message;

  /// SM-2 调度结果（含 `intervalDays` 与 `nextReviewAt`）。
  final Sm2Result? schedule;

  /// 本次作答后的学习状态。
  final String? status;

  /// 写回数据库后的学习记录。
  final StudyWord? studyWord;

  @override
  String toString() => 'StudyAnswerResult(success: $success, '
      'errorCode: $errorCode, message: $message, '
      'status: $status, schedule: $schedule)';
}

class StudyService {
  StudyService._();

  /// 「忘记」按钮评分（答错，`grade < 3`）。
  static const int gradeForget = 1;

  /// 「模糊」按钮评分（答对，低难度因子增量）。
  static const int gradeFuzzy = 3;

  /// 「知道」按钮评分（答对，完全记住）。
  static const int gradeKnow = 5;

  /// 开始一次学习会话，返回 `study_session.id`。
  static Future<int> startSession(
    DatabaseExecutor db,
    DateTime now,
  ) async {
    return SessionDao.startSession(db, now);
  }

  /// 结束学习会话；会话不存在时返回 `E_SESSION_NOT_FOUND` 且不改动时长。
  static Future<SessionResult> endSession(
    DatabaseExecutor db,
    int sessionId,
    DateTime now,
  ) async {
    return SessionDao.endSession(db, sessionId, now);
  }

  /// 解析作答后的学习状态：
  /// - 答错（`grade < 3`）从任意状态回退 `LEARNING`；
  /// - `repetitions >= 5 && intervalDays >= 30` 进入 `MASTERED`；
  /// - 复习入口作答进入 `REVIEWING`；
  /// - 学习入口作答进入 `LEARNING`。
  static String resolveStatus({
    required int grade,
    required int repetitions,
    required int intervalDays,
    required bool fromReview,
  }) {
    if (grade < Sm2Scheduler.passingGrade) {
      return AppConstants.statusLearning;
    }
    if (repetitions >= AppConstants.masteredMinRepetitions &&
        intervalDays >= AppConstants.masteredMinIntervalDays) {
      return AppConstants.statusMastered;
    }
    if (fromReview) {
      return AppConstants.statusReviewing;
    }
    return AppConstants.statusLearning;
  }

  /// 提交一次作答：校验评分 → SM-2 调度 → 单事务写回学习记录与日志。
  ///
  /// [grade] 必须位于 0~5；越界时先抛出 [ArgumentError]，不读写任何表。
  /// [fromReview] 为 false（学习入口）时同时追加 `study_event`；
  /// 为 true（复习入口）时只写 `study_word` 与 `review_log`。
  static Future<StudyAnswerResult> answer(
    Database db,
    int wordId,
    int grade,
    DateTime now, {
    int? sessionId,
    bool fromReview = false,
  }) async {
    if (!isValidSm2Grade(grade)) {
      throw ArgumentError.value(
        grade,
        'grade',
        '记忆评分必须在 $minSm2Grade~$maxSm2Grade 之间',
      );
    }

    return db.transaction<StudyAnswerResult>((Transaction txn) async {
      final Word? word = await WordDao.getWordById(txn, wordId);
      if (word == null) {
        return StudyAnswerResult.fail(null, '单词不存在：$wordId');
      }
      final StudyWord? existing = await StudyDao.getByWordId(txn, wordId);
      final ReviewState state = ReviewState(
        easeFactor: existing?.easeFactor ?? AppConstants.initialEaseFactor,
        repetitions: existing?.repetitions ?? 0,
        intervalDays: existing?.intervalDays ?? 0,
        lastReviewedAt: existing?.lastReviewedAt,
      );
      final Sm2Result result = Sm2Scheduler.next(state, grade, now);
      final String status = resolveStatus(
        grade: grade,
        repetitions: result.repetitions,
        intervalDays: result.intervalDays,
        fromReview: fromReview,
      );
      final StudyWord updated = StudyWord(
        wordId: wordId,
        bookId: word.bookId,
        word: word.word,
        status: status,
        easeFactor: result.easeFactor,
        repetitions: result.repetitions,
        intervalDays: result.intervalDays,
        lastReviewedAt: now,
        nextReviewAt: result.nextReviewAt,
        learnedAt: existing?.learnedAt ?? now,
      );

      await StudyDao.upsert(txn, updated);
      await ReviewLogDao.insertLog(
        txn,
        ReviewLog(
          wordId: wordId,
          grade: grade,
          easeFactor: result.easeFactor,
          repetitions: result.repetitions,
          intervalDays: result.intervalDays,
          reviewedAt: now,
          nextReviewAt: result.nextReviewAt,
        ),
      );
      if (!fromReview) {
        await txn.insert(
          'study_event',
          StudyEvent(
            wordId: wordId,
            sessionId: sessionId,
            eventType: AppConstants.eventStudyCompleted,
            occurredAt: now,
          ).toMap(),
        );
      }
      return StudyAnswerResult.ok(
        schedule: result,
        status: status,
        studyWord: updated,
      );
    });
  }
}
