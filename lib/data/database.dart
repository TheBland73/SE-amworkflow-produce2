/// 数据层公开入口：导出数据库初始化、建表函数与兼容版 `openDatabase`。
library;

export 'app_database.dart';

// 透传 sqflite 常用类型与内存库路径常量（`inMemoryDatabasePath` 等），
// 但隐藏与 app_database.dart 中兼容版签名冲突的旧 `openDatabase`。
export 'package:sqflite/sqflite.dart'
    hide openDatabase, openReadOnlyDatabase;
