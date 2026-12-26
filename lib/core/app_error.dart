/// 统一错误码与错误体定义。
///
/// 所有接口失败时返回统一结构：`{success: false, errorCode, message}`。
library;

/// 全局错误码常量，取值与 spec 第 3.1 节一致。
class ErrorCodes {
  ErrorCodes._();

  static const String assetMissing = 'E_ASSET_MISSING';
  static const String assetParse = 'E_ASSET_PARSE';
  static const String importRollback = 'E_IMPORT_ROLLBACK';
  static const String dbNotReady = 'E_DB_NOT_READY';
  static const String emptyNickname = 'E_EMPTY_NICKNAME';
  static const String nicknameTooLong = 'E_NICKNAME_TOO_LONG';
  static const String gradeOutOfRange = 'E_GRADE_OUT_OF_RANGE';
  static const String invalidDailyGoal = 'E_INVALID_DAILY_GOAL';
  static const String bookNotFound = 'E_BOOK_NOT_FOUND';
  static const String alreadySigned = 'E_ALREADY_SIGNED';
  static const String sessionNotFound = 'E_SESSION_NOT_FOUND';
  static const String danglingSession = 'E_DANGLING_SESSION';

  /// 错误码到中文可读描述的默认映射。
  static const Map<String, String> messages = <String, String>{
    assetMissing: '词库文件缺失',
    assetParse: '词库文件解析失败',
    importRollback: '词库导入失败，已回滚',
    dbNotReady: '数据库尚未就绪，请等待导入完成',
    emptyNickname: '昵称不能为空',
    nicknameTooLong: '昵称长度不能超过 20 个字符',
    gradeOutOfRange: '记忆评分必须在 0~5 之间',
    invalidDailyGoal: '每日学习目标需在 5~200 之间',
    bookNotFound: '词书不存在',
    alreadySigned: '今日已签到',
    sessionNotFound: '会话不存在',
    danglingSession: '存在未结束的学习会话',
  };

  static String messageOf(String? code) {
    if (code == null) {
      return '';
    }
    return messages[code] ?? code;
  }
}

/// 通用错误体 / 操作结果。
class AppError implements Exception {
  const AppError({
    required this.errorCode,
    this.message,
    this.success = false,
  });

  final bool success;
  final String errorCode;
  final String? message;

  String get readableMessage => message ?? ErrorCodes.messageOf(errorCode);

  Map<String, Object?> toJson() => <String, Object?>{
        'success': success,
        'errorCode': errorCode,
        'message': readableMessage,
      };

  @override
  String toString() => 'AppError($errorCode: $readableMessage)';
}

/// 通用操作结果，对应 `{success, errorCode, message}`。
class AppResult {
  const AppResult({
    required this.success,
    this.errorCode,
    this.message,
  });

  factory AppResult.ok([String? message]) =>
      AppResult(success: true, message: message);

  factory AppResult.fail(String errorCode, [String? message]) => AppResult(
        success: false,
        errorCode: errorCode,
        message: message ?? ErrorCodes.messageOf(errorCode),
      );

  final bool success;
  final String? errorCode;
  final String? message;

  bool get isSuccess => success;

  Map<String, Object?> toJson() => <String, Object?>{
        'success': success,
        if (errorCode != null) 'errorCode': errorCode,
        if (message != null) 'message': message,
      };

  @override
  String toString() =>
      'AppResult(success: $success, errorCode: $errorCode, message: $message)';
}
