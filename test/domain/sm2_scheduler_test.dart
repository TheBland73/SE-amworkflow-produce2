import 'package:bei_bei_word/domain/review_state.dart';
import 'package:bei_bei_word/domain/sm2_scheduler.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Sm2Scheduler.next', () {
    final DateTime now = DateTime(2026, 1, 1, 9, 0, 0);

    test('TC-02: grade=5 首次答对返回 EF 2.6、repetitions 1、间隔 1 天', () {
      const state =
          ReviewState(easeFactor: 2.5, repetitions: 0, intervalDays: 0);
      final result = Sm2Scheduler.next(state, 5, now);

      expect(result.easeFactor, closeTo(2.6, 0.0001));
      expect(result.repetitions, 1);
      expect(result.intervalDays, 1);
      expect(result.nextReviewAt, DateTime(2026, 1, 2, 9, 0, 0));
    });

    test('TC-02: 连续第二次答对间隔为 6 天（上次结果可直接作为下次输入）', () {
      const state =
          ReviewState(easeFactor: 2.5, repetitions: 0, intervalDays: 0);
      final first = Sm2Scheduler.next(state, 5, now);
      final second = Sm2Scheduler.next(first, 5, now);

      expect(second.repetitions, 2);
      expect(second.intervalDays, 6);
      expect(second.easeFactor, closeTo(2.7, 0.0001));
      expect(second.nextReviewAt, DateTime(2026, 1, 7, 9, 0, 0));
      expect(first.nextReviewAt, DateTime(2026, 1, 2, 9, 0, 0));
    });

    test('TC-02: grade=2 视为答错，repetitions 归零、间隔重置为 1 天', () {
      const state =
          ReviewState(easeFactor: 2.5, repetitions: 0, intervalDays: 0);
      final result = Sm2Scheduler.next(state, 2, now);

      expect(result.repetitions, 0);
      expect(result.intervalDays, 1);
      // 2.5 + (0.1 - 3 * (0.08 + 3 * 0.02)) = 2.5 - 0.32 = 2.18
      expect(result.easeFactor, closeTo(2.18, 0.0001));
      expect(result.nextReviewAt, DateTime(2026, 1, 2, 9, 0, 0));
    });

    test('TC-02: grade=7 越界抛出 ArgumentError', () {
      const state =
          ReviewState(easeFactor: 2.5, repetitions: 0, intervalDays: 0);
      expect(() => Sm2Scheduler.next(state, 7, now), throwsArgumentError);
    });

    test('grade 为负数同样越界抛出 ArgumentError', () {
      const state =
          ReviewState(easeFactor: 2.5, repetitions: 0, intervalDays: 0);
      expect(() => Sm2Scheduler.next(state, -1, now), throwsArgumentError);
    });

    test('已处于高重复次数时答错会降级并重置间隔为 1 天', () {
      const state =
          ReviewState(easeFactor: 2.7, repetitions: 4, intervalDays: 30);
      final result = Sm2Scheduler.next(state, 1, now);

      expect(result.repetitions, 0);
      expect(result.intervalDays, 1);
      expect(result.nextReviewAt, DateTime(2026, 1, 2, 9, 0, 0));
    });

    test('第三次及以后答对按 round(intervalDays * EF) 计算间隔', () {
      const state =
          ReviewState(easeFactor: 2.5, repetitions: 2, intervalDays: 6);
      final result = Sm2Scheduler.next(state, 5, now);

      expect(result.easeFactor, closeTo(2.6, 0.0001));
      expect(result.repetitions, 3);
      expect(result.intervalDays, 16); // round(6 * 2.6) = 16
      expect(result.nextReviewAt, DateTime(2026, 1, 17, 9, 0, 0));
    });

    test('easeFactor 下限截断到 1.3', () {
      const state =
          ReviewState(easeFactor: 1.3, repetitions: 1, intervalDays: 1);
      final result = Sm2Scheduler.next(state, 0, now);

      expect(result.easeFactor, 1.3);
      expect(result.repetitions, 0);
      expect(result.intervalDays, 1);
    });

    test('间隔天数上限截断到 365 天', () {
      const state =
          ReviewState(easeFactor: 2.5, repetitions: 4, intervalDays: 300);
      final result = Sm2Scheduler.next(state, 5, now);

      expect(result.intervalDays, 365);
      expect(result.nextReviewAt, now.add(const Duration(days: 365)));
    });

    test('间隔天数下限不低于 1 天', () {
      // 状态异常（repetitions>2 但 intervalDays=0）时仍保证最少 1 天。
      const state =
          ReviewState(easeFactor: 2.5, repetitions: 3, intervalDays: 0);
      final result = Sm2Scheduler.next(state, 4, now);

      expect(result.intervalDays, 1);
    });

    test('grade=4 时 easeFactor 保持不变', () {
      const state =
          ReviewState(easeFactor: 2.5, repetitions: 1, intervalDays: 1);
      final result = Sm2Scheduler.next(state, 4, now);

      expect(result.easeFactor, closeTo(2.5, 0.0001));
      expect(result.repetitions, 2);
      expect(result.intervalDays, 6);
    });

    test('ReviewState 保留 lastReviewedAt 并支持 copyWith/fromMap', () {
      final state = ReviewState(
        easeFactor: 2.5,
        repetitions: 1,
        intervalDays: 1,
        lastReviewedAt: now,
      );
      final copied = state.copyWith(repetitions: 2);
      expect(copied.easeFactor, 2.5);
      expect(copied.repetitions, 2);
      expect(copied.intervalDays, 1);
      expect(copied.lastReviewedAt, now);

      final parsed = ReviewState.fromMap(copied.toMap());
      expect(parsed.easeFactor, 2.5);
      expect(parsed.repetitions, 2);
      expect(parsed.intervalDays, 1);
      expect(parsed.lastReviewedAt, now);

      final result = Sm2Scheduler.next(state, 5, now);
      final map = result.toMap();
      expect(map['easeFactor'], result.easeFactor);
      expect(map['repetitions'], result.repetitions);
      expect(map['intervalDays'], result.intervalDays);
      expect(map['nextReviewAt'], result.nextReviewAt.toIso8601String());
    });
  });
}
