import 'dart:math' as math;
import 'models.dart';

/// SuperMemo-2 scheduler. Quality is the SM-2 grade in [0, 5].
/// EF is updated after every response, clamped to a minimum of 1.3.
WordProgress applySm2(
  WordProgress current,
  int quality, {
  required DateTime now,
}) {
  if (quality < 0 || quality > 5) {
    throw RangeError.range(quality, 0, 5, 'quality');
  }
  final q = quality.toDouble();
  final delta = 0.1 - (5 - q) * (0.08 + (5 - q) * 0.02);
  final ease = math.max(1.3, current.ease + delta);
  int repetitions;
  int interval;
  int lapses = current.lapses;
  if (quality < 3) {
    repetitions = 0;
    interval = 1;
    lapses++;
  } else {
    repetitions = current.repetitions + 1;
    if (repetitions == 1) {
      interval = 1;
    } else if (repetitions == 2) {
      interval = 6;
    } else {
      interval = math.max(1, (current.intervalDays * ease).round());
    }
  }
  final ended = now.millisecondsSinceEpoch;
  return WordProgress(
    wordId: current.wordId,
    repetitions: repetitions,
    intervalDays: interval,
    ease: ease,
    dueMs: now.add(Duration(days: interval)).millisecondsSinceEpoch,
    lastReviewMs: ended,
    firstLearnedMs:
        current.firstLearnedMs == 0 ? ended : current.firstLearnedMs,
    lapses: lapses,
  );
}

/// Due words first, then never-due order is handled by the repository.
List<Word> sortDueWords(
    List<Word> words, Map<int, WordProgress> progress, int nowMs) {
  final due = words.where((w) {
    final p = progress[w.id];
    return p != null && p.dueMs <= nowMs;
  }).toList();
  due.sort((a, b) {
    final byDue = progress[a.id]!.dueMs.compareTo(progress[b.id]!.dueMs);
    return byDue != 0 ? byDue : a.id.compareTo(b.id);
  });
  return due;
}
