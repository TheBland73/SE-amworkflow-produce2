class Word {
  const Word({
    required this.id,
    required this.bookCode,
    required this.word,
    required this.phonetic,
    required this.definition,
    required this.example,
  });

  final int id;
  final String bookCode;
  final String word;
  final String phonetic;
  final String definition;
  final String example;
}

class WordProgress {
  const WordProgress({
    required this.wordId,
    this.repetitions = 0,
    this.intervalDays = 0,
    this.ease = 2.5,
    this.dueMs = 0,
    this.lastReviewMs = 0,
    this.firstLearnedMs = 0,
    this.lapses = 0,
  });

  final int wordId;
  final int repetitions;
  final int intervalDays;
  final double ease;
  final int dueMs;
  final int lastReviewMs;
  final int firstLearnedMs;
  final int lapses;
}

class ReviewEvent {
  const ReviewEvent({
    required this.wordId,
    required this.kind,
    required this.quality,
    required this.durationMs,
    required this.endedMs,
  });

  final int wordId;
  final String kind; // learn | review
  final int quality;
  final int durationMs;
  final int endedMs;
}

class StudyStats {
  const StudyStats({
    this.learnedWords = 0,
    this.reviewCount = 0,
    this.totalReviews = 0,
    this.totalDurationMs = 0,
  });

  final int learnedWords;
  final int reviewCount;
  final int totalReviews;
  final int totalDurationMs;

  String get formattedDuration {
    final totalSeconds = totalDurationMs ~/ 1000;
    final h = totalSeconds ~/ 3600;
    final m = (totalSeconds % 3600) ~/ 60;
    final s = totalSeconds % 60;
    if (h > 0) return '$h 小时 $m 分钟';
    if (m > 0) return '$m 分钟 $s 秒';
    return '$s 秒';
  }
}

/// Pure aggregation used by both SQLite-backed state and unit tests.
StudyStats summarizeEvents(List<ReviewEvent> events, int learnedWords) {
  var reviews = 0;
  var total = 0;
  var duration = 0;
  for (final e in events) {
    total++;
    if (e.kind == 'review') reviews++;
    if (e.durationMs > 0) duration += e.durationMs;
  }
  return StudyStats(
    learnedWords: learnedWords,
    reviewCount: reviews,
    totalReviews: total,
    totalDurationMs: duration,
  );
}
