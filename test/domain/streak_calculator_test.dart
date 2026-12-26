import 'package:bei_bei_word/domain/streak_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('StreakCalculator.compute', () {
    test(
        'TC-03: [1/1, 1/2, 1/3, 1/5], today=1/5 得 todaySigned=true, current=1, longest=3',
        () {
      final dates = <DateTime>[
        DateTime(2026, 1, 1),
        DateTime(2026, 1, 2),
        DateTime(2026, 1, 3),
        DateTime(2026, 1, 5),
      ];
      final result = StreakCalculator.compute(dates, DateTime(2026, 1, 5));

      expect(result.todaySigned, isTrue);
      expect(result.currentStreak, 1);
      expect(result.longestStreak, 3);
    });

    test('今天未签到但昨天已签到：从昨天起向过去连续计数', () {
      final dates = <DateTime>[
        DateTime(2026, 1, 1),
        DateTime(2026, 1, 2),
        DateTime(2026, 1, 3),
      ];
      final result = StreakCalculator.compute(dates, DateTime(2026, 1, 4));

      expect(result.todaySigned, isFalse);
      expect(result.currentStreak, 3);
      expect(result.longestStreak, 3);
    });

    test('今天与昨天均未签到：当前连续天数为 0，历史最长保留', () {
      final dates = <DateTime>[
        DateTime(2026, 1, 1),
        DateTime(2026, 1, 2),
        DateTime(2026, 1, 3),
        DateTime(2026, 1, 5),
      ];
      final result = StreakCalculator.compute(dates, DateTime(2026, 1, 7));

      expect(result.todaySigned, isFalse);
      expect(result.currentStreak, 0);
      expect(result.longestStreak, 3);
    });

    test('空签到列表返回全零', () {
      final result = StreakCalculator.compute(
        const <DateTime>[],
        DateTime(2026, 1, 5),
      );

      expect(result.todaySigned, isFalse);
      expect(result.currentStreak, 0);
      expect(result.longestStreak, 0);
    });

    test('同一天重复日期只计一次', () {
      final dates = <DateTime>[
        DateTime(2026, 1, 1, 8),
        DateTime(2026, 1, 1, 20),
        DateTime(2026, 1, 2, 9),
      ];
      final result = StreakCalculator.compute(dates, DateTime(2026, 1, 2, 23));

      expect(result.todaySigned, isTrue);
      expect(result.currentStreak, 2);
      expect(result.longestStreak, 2);
    });

    test('跨月与跨年连续计数正确', () {
      final dates = <DateTime>[
        DateTime(2025, 12, 30),
        DateTime(2025, 12, 31),
        DateTime(2026, 1, 1),
        DateTime(2026, 1, 2),
      ];
      final result = StreakCalculator.compute(dates, DateTime(2026, 1, 2));

      expect(result.todaySigned, isTrue);
      expect(result.currentStreak, 4);
      expect(result.longestStreak, 4);
    });

    test('乱序输入不影响最长连续天数', () {
      final dates = <DateTime>[
        DateTime(2026, 1, 5),
        DateTime(2026, 1, 1),
        DateTime(2026, 1, 2),
        DateTime(2026, 1, 3),
      ];
      final result = StreakCalculator.compute(dates, DateTime(2026, 1, 5));

      expect(result.todaySigned, isTrue);
      expect(result.currentStreak, 1);
      expect(result.longestStreak, 3);
    });

    test('与当天不同时刻的 today 按同一自然日判定', () {
      final dates = <DateTime>[DateTime(2026, 1, 5, 23, 59, 59)];
      final result =
          StreakCalculator.compute(dates, DateTime(2026, 1, 5, 0, 0, 1));

      expect(result.todaySigned, isTrue);
      expect(result.currentStreak, 1);
      expect(result.longestStreak, 1);
    });

    test('StreakResult.toMap 输出与 spec 1.5 字段一致', () {
      final result = StreakCalculator.compute(
        <DateTime>[DateTime(2026, 1, 5)],
        DateTime(2026, 1, 5),
      );
      expect(result.toMap(), <String, Object?>{
        'todaySigned': true,
        'currentStreak': 1,
        'longestStreak': 1,
      });
    });
  });
}
