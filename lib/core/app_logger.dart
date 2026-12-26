/// 轻量日志工具，统一输出到 dart:developer 日志通道。
library;

import 'dart:developer' as developer;

class AppLogger {
  AppLogger._();

  static const String defaultTag = 'BeiBeiWord';

  static void debug(String message, {String tag = defaultTag}) {
    developer.log(message, name: tag, level: 500);
  }

  static void info(String message, {String tag = defaultTag}) {
    developer.log(message, name: tag, level: 800);
  }

  static void warn(String message, {String tag = defaultTag}) {
    developer.log(message, name: tag, level: 900);
  }

  static void error(
    String message, {
    Object? error,
    StackTrace? stackTrace,
    String tag = defaultTag,
  }) {
    developer.log(
      message,
      name: tag,
      level: 1000,
      error: error,
      stackTrace: stackTrace,
    );
  }
}
