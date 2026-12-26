/// 签到连续天数计算器（纯 Dart，不依赖 Flutter）。
///
/// 以本地时区 `year-month-day` 作为自然日键，同一自然日重复出现只计一次。
library;

/// 连续签到计算结果，对应 spec 1.5 的输出字段。
class StreakResult {
  const StreakResult({
    required this.todaySigned,
    required this.currentStreak,
    required this.longestStreak,
  });

  /// 当天是否已签到。
  final bool todaySigned;

  /// 当前连续签到天数：从今天或昨天起向过去连续计数。
  final int currentStreak;

  /// 历史最长连续签到天数。
  final int longestStreak;

  Map<String, Object?> toMap() => <String, Object?>{
        'todaySigned': todaySigned,
        'currentStreak': currentStreak,
        'longestStreak': longestStreak,
      };

  @override
  String toString() => 'StreakResult(todaySigned: $todaySigned, '
      'currentStreak: $currentStreak, longestStreak: $longestStreak)';
}

class StreakCalculator {
  StreakCalculator._();

  /// 根据历史签到日期集合与当天日期计算连续签到情况。
  ///
  /// [signDates] 中同一天出现多次只计一次；自然日按日期对象的
  /// `year-month-day` 取值（本地时区）。
  static StreakResult compute(List<DateTime> signDates, DateTime today) {
    final Map<int, DateTime> uniqueDays = <int, DateTime>{};
    for (final date in signDates) {
      uniqueDays.putIfAbsent(_dayKey(date), () => _dayOnly(date));
    }

    final DateTime todayDay = _dayOnly(today);
    final int todayKey = _dayKey(today);
    final bool todaySigned = uniqueDays.containsKey(todayKey);

    // longestStreak：升序遍历去重后的自然日，相邻相差 1 天则延续当前连续段。
    final List<DateTime> sortedDays = uniqueDays.values.toList()
      ..sort((DateTime a, DateTime b) => _utcDay(a).compareTo(_utcDay(b)));
    var longestStreak = 0;
    var running = 0;
    DateTime? previous;
    for (final day in sortedDays) {
      if (previous != null && _daysBetween(previous, day) == 1) {
        running += 1;
      } else {
        running = 1;
      }
      if (running > longestStreak) {
        longestStreak = running;
      }
      previous = day;
    }

    // currentStreak：从今天或昨天起向过去连续计数。
    DateTime? cursor;
    if (uniqueDays.containsKey(todayKey)) {
      cursor = todayDay;
    } else {
      final DateTime yesterdayDay = _previousDay(todayDay);
      if (uniqueDays.containsKey(_dayKey(yesterdayDay))) {
        cursor = yesterdayDay;
      }
    }

    var currentStreak = 0;
    while (cursor != null && uniqueDays.containsKey(_dayKey(cursor))) {
      currentStreak += 1;
      cursor = _previousDay(cursor);
    }

    return StreakResult(
      todaySigned: todaySigned,
      currentStreak: currentStreak,
      longestStreak: longestStreak,
    );
  }

  /// 自然日键：`year * 10000 + month * 100 + day`。
  static int _dayKey(DateTime date) =>
      date.year * 10000 + date.month * 100 + date.day;

  /// 仅保留日期部分（本地时区零点）。
  static DateTime _dayOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  static DateTime _previousDay(DateTime day) =>
      DateTime(day.year, day.month, day.day - 1);

  /// 转为 UTC 零点，避免夏令时导致 `Duration.inDays` 舍入偏差。
  static DateTime _utcDay(DateTime day) =>
      DateTime.utc(day.year, day.month, day.day);

  static int _daysBetween(DateTime earlier, DateTime later) =>
      _utcDay(later).difference(_utcDay(earlier)).inDays;
}
