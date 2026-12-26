/// 全局常量：应用信息、词书标识、设置范围、会话时长上限与状态枚举。
library;

class AppConstants {
  AppConstants._();

  static const String appName = '贝贝单词';
  static const String appVersion = '1.0.0';

  // 词书
  static const String bookCet4 = 'cet4';
  static const String bookCet6 = 'cet6';
  static const List<String> bookIds = <String>[bookCet4, bookCet6];

  // 每日目标
  static const int defaultDailyGoal = 20;
  static const int minDailyGoal = 5;
  static const int maxDailyGoal = 200;

  // 昵称与头像
  static const int minNicknameLength = 1;
  static const int maxNicknameLength = 20;
  static const List<String> avatarIds = <String>['1', '2', '3', '4'];

  // 会话时长
  static const int maxSessionDurationSec = 7200;
  static const Duration maxSessionDuration =
      Duration(seconds: maxSessionDurationSec);

  // 数据库与 app_meta 键
  static const int schemaVersion = 1;
  static const String keySchemaVersion = 'schema_version';
  static const String keySeedImported = 'seed_imported';
  static const String keyCurrentBook = 'current_book';
  static const String keyDailyGoal = 'daily_goal';
  static const String keyNickname = 'nickname';
  static const String keyAvatarId = 'avatar_id';
  static const String keyShowPhonetic = 'show_phonetic';
  static const String keyDarkMode = 'dark_mode';
  static const String keyLastDailyWordDate = 'last_daily_word_date';
  static const String keyLastDailyWordId = 'last_daily_word_id';

  // 学习状态
  static const String statusNew = 'NEW';
  static const String statusLearning = 'LEARNING';
  static const String statusReviewing = 'REVIEWING';
  static const String statusMastered = 'MASTERED';
  static const List<String> studyStatuses = <String>[
    statusNew,
    statusLearning,
    statusReviewing,
    statusMastered,
  ];

  // 学习事件
  static const String eventStudyCompleted = 'STUDY_COMPLETED';
  static const String eventDone = 'DONE';

  // SM-2 边界
  static const double initialEaseFactor = 2.5;
  static const double minEaseFactor = 1.3;
  static const int minIntervalDays = 1;
  static const int maxIntervalDays = 365;
  static const int masteredMinRepetitions = 5;
  static const int masteredMinIntervalDays = 30;
}

/// 把数据库中的时间值（毫秒整数或 ISO 字符串）解析为 [DateTime]。
DateTime? parseDateTimeValue(Object? value) {
  if (value == null) {
    return null;
  }
  if (value is int) {
    return DateTime.fromMillisecondsSinceEpoch(value);
  }
  if (value is double) {
    return DateTime.fromMillisecondsSinceEpoch(value.round());
  }
  if (value is String) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    final asInt = int.tryParse(trimmed);
    if (asInt != null) {
      return DateTime.fromMillisecondsSinceEpoch(asInt);
    }
    return DateTime.tryParse(trimmed);
  }
  return null;
}
