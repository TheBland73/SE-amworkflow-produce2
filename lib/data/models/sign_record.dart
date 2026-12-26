/// 签到记录模型。
library;

import '../../core/constants.dart';

class SignRecord {
  const SignRecord({
    required this.day,
    required this.signedAt,
  });

  final String day;
  final DateTime signedAt;

  Map<String, Object?> toMap() => <String, Object?>{
        'day': day,
        'signed_at': signedAt.millisecondsSinceEpoch,
      };

  factory SignRecord.fromMap(Map<String, Object?> map) => SignRecord(
        day: (map['day'] as String?) ?? '',
        signedAt: parseDateTimeValue(map['signed_at']) ??
            DateTime.fromMillisecondsSinceEpoch(0),
      );
}
