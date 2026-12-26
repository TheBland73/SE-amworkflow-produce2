/// 复习作答日志模型。
library;

import '../../core/constants.dart';

class ReviewLog {
  const ReviewLog({
    this.id,
    required this.wordId,
    required this.grade,
    required this.easeFactor,
    required this.repetitions,
    required this.intervalDays,
    required this.reviewedAt,
    this.nextReviewAt,
  });

  final int? id;
  final int wordId;
  final int grade;
  final double easeFactor;
  final int repetitions;
  final int intervalDays;
  final DateTime reviewedAt;
  final DateTime? nextReviewAt;

  Map<String, Object?> toMap() => <String, Object?>{
        if (id != null) 'id': id,
        'word_id': wordId,
        'grade': grade,
        'ease_factor': easeFactor,
        'repetitions': repetitions,
        'interval_days': intervalDays,
        'reviewed_at': reviewedAt.millisecondsSinceEpoch,
        'next_review_at': nextReviewAt?.millisecondsSinceEpoch,
        'created_at': reviewedAt.millisecondsSinceEpoch,
      };

  factory ReviewLog.fromMap(Map<String, Object?> map) => ReviewLog(
        id: (map['id'] as num?)?.toInt(),
        wordId: (map['word_id'] as num?)?.toInt() ?? 0,
        grade: (map['grade'] as num?)?.toInt() ?? 0,
        easeFactor:
            (map['ease_factor'] as num?)?.toDouble() ?? AppConstants.initialEaseFactor,
        repetitions: (map['repetitions'] as num?)?.toInt() ?? 0,
        intervalDays: (map['interval_days'] as num?)?.toInt() ?? 0,
        reviewedAt: parseDateTimeValue(map['reviewed_at']) ??
            DateTime.fromMillisecondsSinceEpoch(0),
        nextReviewAt: parseDateTimeValue(map['next_review_at']),
      );
}
