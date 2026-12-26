/// 单词学习记录模型与学习状态常量。
library;

import '../../core/constants.dart';

class StudyStatus {
  StudyStatus._();

  static const String newWord = AppConstants.statusNew;
  static const String learning = AppConstants.statusLearning;
  static const String reviewing = AppConstants.statusReviewing;
  static const String mastered = AppConstants.statusMastered;

  static const List<String> values = AppConstants.studyStatuses;
}

class StudyWord {
  const StudyWord({
    required this.wordId,
    this.bookId,
    this.word,
    this.status = AppConstants.statusNew,
    this.easeFactor = AppConstants.initialEaseFactor,
    this.repetitions = 0,
    this.intervalDays = 0,
    this.lastReviewedAt,
    this.nextReviewAt,
    this.learnedAt,
  });

  final int wordId;
  final String? bookId;
  final String? word;
  final String status;
  final double easeFactor;
  final int repetitions;
  final int intervalDays;
  final DateTime? lastReviewedAt;
  final DateTime? nextReviewAt;
  final DateTime? learnedAt;

  Map<String, Object?> toMap() => <String, Object?>{
        'word_id': wordId,
        'book_id': bookId,
        'word': word,
        'status': status,
        'ease_factor': easeFactor,
        'repetitions': repetitions,
        'interval_days': intervalDays,
        'last_reviewed_at': lastReviewedAt?.millisecondsSinceEpoch,
        'next_review_at': nextReviewAt?.millisecondsSinceEpoch,
        'learned_at': learnedAt?.millisecondsSinceEpoch,
      };

  factory StudyWord.fromMap(Map<String, Object?> map) => StudyWord(
        wordId: (map['word_id'] as num?)?.toInt() ??
            (map['id'] as num?)?.toInt() ??
            0,
        bookId: map['book_id'] as String?,
        word: map['word'] as String?,
        status: (map['status'] as String?) ?? AppConstants.statusNew,
        easeFactor:
            (map['ease_factor'] as num?)?.toDouble() ?? AppConstants.initialEaseFactor,
        repetitions: (map['repetitions'] as num?)?.toInt() ?? 0,
        intervalDays: (map['interval_days'] as num?)?.toInt() ?? 0,
        lastReviewedAt: parseDateTimeValue(map['last_reviewed_at']),
        nextReviewAt: parseDateTimeValue(map['next_review_at']),
        learnedAt: parseDateTimeValue(map['learned_at']),
      );

  StudyWord copyWith({
    int? wordId,
    String? bookId,
    String? word,
    String? status,
    double? easeFactor,
    int? repetitions,
    int? intervalDays,
    DateTime? lastReviewedAt,
    DateTime? nextReviewAt,
    DateTime? learnedAt,
  }) =>
      StudyWord(
        wordId: wordId ?? this.wordId,
        bookId: bookId ?? this.bookId,
        word: word ?? this.word,
        status: status ?? this.status,
        easeFactor: easeFactor ?? this.easeFactor,
        repetitions: repetitions ?? this.repetitions,
        intervalDays: intervalDays ?? this.intervalDays,
        lastReviewedAt: lastReviewedAt ?? this.lastReviewedAt,
        nextReviewAt: nextReviewAt ?? this.nextReviewAt,
        learnedAt: learnedAt ?? this.learnedAt,
      );
}
