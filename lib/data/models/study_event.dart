/// 学习事件模型（学习完成等）。
library;

import '../../core/constants.dart';

class StudyEvent {
  const StudyEvent({
    this.id,
    required this.wordId,
    this.sessionId,
    this.eventType = AppConstants.eventStudyCompleted,
    required this.occurredAt,
  });

  final int? id;
  final int wordId;
  final int? sessionId;
  final String eventType;
  final DateTime occurredAt;

  Map<String, Object?> toMap() => <String, Object?>{
        if (id != null) 'id': id,
        'word_id': wordId,
        'session_id': sessionId,
        'event_type': eventType,
        'event': eventType == AppConstants.eventStudyCompleted
            ? AppConstants.eventDone
            : eventType,
        'occurred_at': occurredAt.millisecondsSinceEpoch,
        'created_at': occurredAt.millisecondsSinceEpoch,
      };

  factory StudyEvent.fromMap(Map<String, Object?> map) => StudyEvent(
        id: (map['id'] as num?)?.toInt(),
        wordId: (map['word_id'] as num?)?.toInt() ?? 0,
        sessionId: (map['session_id'] as num?)?.toInt(),
        eventType: (map['event_type'] as String?) ??
            (map['event'] as String?) ??
            AppConstants.eventStudyCompleted,
        occurredAt: parseDateTimeValue(map['occurred_at']) ??
            parseDateTimeValue(map['created_at']) ??
            DateTime.fromMillisecondsSinceEpoch(0),
      );
}
