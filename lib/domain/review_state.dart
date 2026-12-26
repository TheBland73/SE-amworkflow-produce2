/// SM-2 调度器输入/输出值对象（纯 Dart，不依赖 Flutter）。
library;

/// 记忆表现评分，取值 0~5（0=完全忘记，5=完全记住）。
typedef Sm2Grade = int;

/// 评分合法区间下限。
const int minSm2Grade = 0;

/// 评分合法区间上限。
const int maxSm2Grade = 5;

/// 判断评分是否落在 0~5 的合法区间内。
bool isValidSm2Grade(int grade) => grade >= minSm2Grade && grade <= maxSm2Grade;

/// SM-2 调度器输入状态，对应 spec 1.3 的 Request 字段。
class ReviewState {
  const ReviewState({
    this.easeFactor = 2.5,
    this.repetitions = 0,
    this.intervalDays = 0,
    this.lastReviewedAt,
  });

  /// 记忆难度因子，初始 2.5，下限 1.3。
  final double easeFactor;

  /// 连续答对次数，初始 0。
  final int repetitions;

  /// 当前间隔天数，初始 0。
  final int intervalDays;

  /// 上次复习时间，首次学习为空。
  final DateTime? lastReviewedAt;

  ReviewState copyWith({
    double? easeFactor,
    int? repetitions,
    int? intervalDays,
    DateTime? lastReviewedAt,
  }) =>
      ReviewState(
        easeFactor: easeFactor ?? this.easeFactor,
        repetitions: repetitions ?? this.repetitions,
        intervalDays: intervalDays ?? this.intervalDays,
        lastReviewedAt: lastReviewedAt ?? this.lastReviewedAt,
      );

  Map<String, Object?> toMap() => <String, Object?>{
        'easeFactor': easeFactor,
        'repetitions': repetitions,
        'intervalDays': intervalDays,
        'lastReviewedAt': lastReviewedAt?.toIso8601String(),
      };

  factory ReviewState.fromMap(Map<String, Object?> map) => ReviewState(
        easeFactor: (map['easeFactor'] as num?)?.toDouble() ?? 2.5,
        repetitions: (map['repetitions'] as num?)?.toInt() ?? 0,
        intervalDays: (map['intervalDays'] as num?)?.toInt() ?? 0,
        lastReviewedAt: map['lastReviewedAt'] == null
            ? null
            : DateTime.tryParse(map['lastReviewedAt'].toString()),
      );

  @override
  String toString() => 'ReviewState(easeFactor: $easeFactor, '
      'repetitions: $repetitions, intervalDays: $intervalDays, '
      'lastReviewedAt: $lastReviewedAt)';
}

/// SM-2 调度器输出结果，对应 spec 1.3 的 Response 字段。
///
/// 继承 [ReviewState]，使上一次调度结果可直接作为下一次 `next` 调用的输入状态。
class Sm2Result extends ReviewState {
  const Sm2Result({
    required super.easeFactor,
    required super.repetitions,
    required super.intervalDays,
    super.lastReviewedAt,
    required this.nextReviewAt,
  });

  /// 下次复习时间 = `now` + `intervalDays` 天。
  final DateTime nextReviewAt;

  @override
  Sm2Result copyWith({
    double? easeFactor,
    int? repetitions,
    int? intervalDays,
    DateTime? lastReviewedAt,
    DateTime? nextReviewAt,
  }) =>
      Sm2Result(
        easeFactor: easeFactor ?? this.easeFactor,
        repetitions: repetitions ?? this.repetitions,
        intervalDays: intervalDays ?? this.intervalDays,
        lastReviewedAt: lastReviewedAt ?? this.lastReviewedAt,
        nextReviewAt: nextReviewAt ?? this.nextReviewAt,
      );

  @override
  Map<String, Object?> toMap() => <String, Object?>{
        'easeFactor': easeFactor,
        'repetitions': repetitions,
        'intervalDays': intervalDays,
        'nextReviewAt': nextReviewAt.toIso8601String(),
      };

  @override
  String toString() => 'Sm2Result(easeFactor: $easeFactor, '
      'repetitions: $repetitions, intervalDays: $intervalDays, '
      'nextReviewAt: $nextReviewAt)';
}
