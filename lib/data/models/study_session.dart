/// 学习会话模型。
library;

import '../../core/constants.dart';

class StudySession {
  const StudySession({
    this.id,
    required this.startedAt,
    this.endedAt,
  });

  final int? id;
  final DateTime startedAt;
  final DateTime? endedAt;

  bool get isDangling => endedAt == null;

  int get durationSec {
    final end = endedAt;
    if (end == null) {
      return 0;
    }
    var seconds = end.difference(startedAt).inSeconds;
    if (seconds < 0) {
      seconds = 0;
    }
    if (seconds > AppConstants.maxSessionDurationSec) {
      seconds = AppConstants.maxSessionDurationSec;
    }
    return seconds;
  }

  Map<String, Object?> toMap() => <String, Object?>{
        if (id != null) 'id': id,
        'started_at': startedAt.millisecondsSinceEpoch,
        'ended_at': endedAt?.millisecondsSinceEpoch,
      };

  factory StudySession.fromMap(Map<String, Object?> map) => StudySession(
        id: (map['id'] as num?)?.toInt(),
        startedAt: parseDateTimeValue(map['started_at']) ??
            DateTime.fromMillisecondsSinceEpoch(0),
        endedAt: parseDateTimeValue(map['ended_at']),
      );
}
