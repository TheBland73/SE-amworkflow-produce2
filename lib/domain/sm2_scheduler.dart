/// SM-2 间隔重复调度器（纯 Dart，不依赖 Flutter）。
///
/// 规则对应 spec 1.3 与 3.2：
/// - `grade >= 3` 视为答对，`repetitions + 1`；`grade < 3` 视为答错，
///   `repetitions = 0`、`intervalDays = 1`。
/// - `easeFactor' = easeFactor + (0.1 - (5 - grade) * (0.08 + (5 - grade) * 0.02))`，
///   下限截断到 1.3。
/// - 间隔：第 1 次答对 1 天，第 2 次答对 6 天，之后
///   `round(intervalDays * easeFactor')` 天，并截断在 1~365 天。
/// - `nextReviewAt = now + intervalDays 天`。
library;

import 'review_state.dart';

class Sm2Scheduler {
  Sm2Scheduler._();

  /// 难度因子下限。
  static const double minEaseFactor = 1.3;

  /// 间隔天数下限。
  static const int minIntervalDays = 1;

  /// 间隔天数上限。
  static const int maxIntervalDays = 365;

  /// 答对阈值：评分 >= 3 视为答对。
  static const int passingGrade = 3;

  /// 第 1 次答对的固定间隔（天）。
  static const int firstIntervalDays = 1;

  /// 第 2 次答对的固定间隔（天）。
  static const int secondIntervalDays = 6;

  /// 根据当前学习状态、本次记忆表现评分与学习时间计算下一次调度结果。
  ///
  /// [grade] 必须在 0~5 之间，否则抛出 [ArgumentError]（不产生任何写入）。
  static Sm2Result next(
    ReviewState state,
    Sm2Grade grade,
    DateTime now,
  ) {
    if (!isValidSm2Grade(grade)) {
      throw ArgumentError.value(
        grade,
        'grade',
        '记忆评分必须在 $minSm2Grade~$maxSm2Grade 之间',
      );
    }

    final int repetitions;
    final int intervalDays;

    if (grade >= passingGrade) {
      repetitions = state.repetitions + 1;
      if (repetitions == 1) {
        intervalDays = firstIntervalDays;
      } else if (repetitions == 2) {
        intervalDays = secondIntervalDays;
      } else {
        intervalDays = (state.intervalDays * _updatedEaseFactor(state, grade))
            .round()
            .clamp(minIntervalDays, maxIntervalDays);
      }
    } else {
      repetitions = 0;
      intervalDays = firstIntervalDays;
    }

    return Sm2Result(
      easeFactor: _updatedEaseFactor(state, grade),
      repetitions: repetitions,
      intervalDays: intervalDays,
      nextReviewAt: now.add(Duration(days: intervalDays)),
    );
  }

  static double _updatedEaseFactor(ReviewState state, Sm2Grade grade) {
    final int diff = 5 - grade;
    final double raw = state.easeFactor + (0.1 - diff * (0.08 + diff * 0.02));
    return raw < minEaseFactor ? minEaseFactor : raw;
  }
}
