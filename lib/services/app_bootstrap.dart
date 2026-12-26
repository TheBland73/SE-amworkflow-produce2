/// 应用启动门控状态机：数据库打开 → 悬挂会话清理 → 词书导入 → READY。
library;

import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../core/app_error.dart';
import '../core/app_logger.dart';
import '../data/app_database.dart';
import 'seed_importer.dart';
import 'startup_cleaner.dart';

/// 启动门控状态：`IDLE → LOADING_ASSETS → IMPORTING → READY`，失败进入 `FAILED`。
enum GateState {
  idle,
  loadingAssets,
  importing,
  ready,
  failed,
}

class AppBootstrap {
  AppBootstrap({DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;

  final ValueNotifier<GateState> state =
      ValueNotifier<GateState>(GateState.idle);

  String? errorCode;
  String? errorMessage;

  Database? _db;

  /// 已打开的数据库；仅在初始化成功后可用。
  Database? get database => _db;

  bool get isReady => state.value == GateState.ready;

  /// 执行启动流程；失败进入 [GateState.failed]，可再次调用 [retry]。
  Future<void> run() async {
    if (state.value == GateState.ready ||
        state.value == GateState.loadingAssets ||
        state.value == GateState.importing) {
      return;
    }
    errorCode = null;
    errorMessage = null;
    _setState(GateState.loadingAssets);
    try {
      final db = _db ?? await AppDatabase.instance.database;
      _db = db;
      await StartupCleaner.cleanupSessions(db, _clock());
      _setState(GateState.importing);
      final result = await SeedImporter.importAll(db);
      if (!result.success) {
        errorCode = result.errorCode;
        errorMessage = result.message ?? ErrorCodes.messageOf(result.errorCode);
        AppLogger.warn('启动导入失败：${result.errorCode} ${result.message ?? ''}');
        _setState(GateState.failed);
        return;
      }
      _setState(GateState.ready);
    } catch (error, stackTrace) {
      AppLogger.error('应用启动失败', error: error, stackTrace: stackTrace);
      errorCode = ErrorCodes.importRollback;
      errorMessage = '应用初始化失败：$error';
      _setState(GateState.failed);
    }
  }

  /// 失败后重试：重新进入导入流程。
  Future<void> retry() async {
    if (state.value == GateState.failed) {
      _setState(GateState.idle);
    }
    await run();
  }

  /// READY 之前拒绝查询词库，返回 `E_DB_NOT_READY`。
  Future<Database> requireDatabase() async {
    if (state.value != GateState.ready || _db == null) {
      throw AppError(
        errorCode: ErrorCodes.dbNotReady,
        message: ErrorCodes.messageOf(ErrorCodes.dbNotReady),
      );
    }
    return _db!;
  }

  void _setState(GateState next) {
    state.value = next;
  }

  void dispose() {
    state.dispose();
  }
}
