import 'package:beibei_words/domain/day_key.dart';
import 'package:beibei_words/domain/models.dart';
import 'package:beibei_words/domain/sm2.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final start = DateTime(2026, 1, 1, 9);
  const fresh = WordProgress(wordId: 1);

  group('SM-2 scheduler', () {
    test('first successful response is due after one day', () {
      final p = applySm2(fresh, 4, now: start);
      expect(p.repetitions, 1);
      expect(p.intervalDays, 1);
      expect(p.ease, closeTo(2.5, 1e-9));
      expect(DateTime.fromMillisecondsSinceEpoch(p.dueMs),
          start.add(const Duration(days: 1)));
      expect(p.firstLearnedMs, start.millisecondsSinceEpoch);
      expect(p.lastReviewMs, start.millisecondsSinceEpoch);
      expect(p.lapses, 0);
    });

    test('second and third successful responses follow 6 days then EF growth',
        () {
      final p1 = applySm2(fresh, 4, now: start);
      final p2 = applySm2(p1, 4, now: start.add(const Duration(days: 1)));
      expect(p2.repetitions, 2);
      expect(p2.intervalDays, 6);
      final p3 = applySm2(p2, 4, now: start.add(const Duration(days: 7)));
      expect(p3.repetitions, 3);
      expect(p3.intervalDays, 15);
      expect(p3.ease, closeTo(2.5, 1e-9));
      expect(p3.firstLearnedMs, p1.firstLearnedMs);
    });

    test('quality 5 increases EF and lengthens the next interval', () {
      final p = applySm2(fresh, 5, now: start);
      expect(p.ease, closeTo(2.6, 1e-9));
      expect(p.intervalDays, 1);
    });

    test(
        'forgotten word resets repetitions to one-day relearning and records lapse',
        () {
      var p = applySm2(fresh, 4, now: start);
      p = applySm2(p, 4, now: start.add(const Duration(days: 1)));
      p = applySm2(p, 4, now: start.add(const Duration(days: 7)));
      expect(p.intervalDays, 15);
      final lapsed = applySm2(p, 1, now: start.add(const Duration(days: 22)));
      expect(lapsed.repetitions, 0);
      expect(lapsed.intervalDays, 1);
      expect(lapsed.lapses, 1);
      expect(lapsed.ease, lessThan(p.ease));
      expect(lapsed.dueMs,
          start.add(const Duration(days: 23)).millisecondsSinceEpoch);
    });

    test('EF never drops below 1.3 and invalid quality is rejected', () {
      var p = const WordProgress(wordId: 1, ease: 1.31);
      p = applySm2(p, 0, now: start);
      expect(p.ease, 1.3);
      expect(() => applySm2(fresh, 6, now: start), throwsRangeError);
      expect(() => applySm2(fresh, -1, now: start), throwsRangeError);
    });

    test('due ordering is by due timestamp then word id', () {
      const a = Word(
          id: 1,
          bookCode: 'cet4',
          word: 'a',
          phonetic: '',
          definition: 'a',
          example: '');
      const b = Word(
          id: 2,
          bookCode: 'cet4',
          word: 'b',
          phonetic: '',
          definition: 'b',
          example: '');
      const c = Word(
          id: 3,
          bookCode: 'cet4',
          word: 'c',
          phonetic: '',
          definition: 'c',
          example: '');
      final map = {
        1: const WordProgress(wordId: 1, dueMs: 50),
        2: const WordProgress(wordId: 2, dueMs: 40),
        3: const WordProgress(wordId: 3, dueMs: 900),
      };
      final sorted = sortDueWords([c, a, b], map, 60);
      expect(sorted.map((e) => e.id), [2, 1]);
    });
  });

  group('local day key, streak and event summary', () {
    test('streak is consecutive and alive before today sign-in', () {
      final days = {'2026-01-01', '2026-01-02', '2026-01-03'};
      expect(calcStreak(days, DateTime(2026, 1, 3, 23)), 3);
      expect(calcStreak(days, DateTime(2026, 1, 4, 8)), 3);
      expect(calcStreak(days, DateTime(2026, 1, 5, 8)), 0);
      expect(dayKey(DateTime(2026, 1, 5, 8)), '2026-01-05');
    });

    test('statistics aggregate events and ignore negative durations', () {
      final stats = summarizeEvents(const [
        ReviewEvent(
            wordId: 1, kind: 'learn', quality: 4, durationMs: 2500, endedMs: 1),
        ReviewEvent(
            wordId: 1,
            kind: 'review',
            quality: 4,
            durationMs: 3500,
            endedMs: 2),
        ReviewEvent(
            wordId: 2, kind: 'review', quality: 3, durationMs: -99, endedMs: 3),
      ], 2);
      expect(stats.learnedWords, 2);
      expect(stats.totalReviews, 3);
      expect(stats.reviewCount, 2);
      expect(stats.totalDurationMs, 6000);
      expect(stats.formattedDuration, '6 秒');
    });
  });
}
