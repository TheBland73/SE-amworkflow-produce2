# 验证记录

以下命令在交付工作区 `runs/20261226T101610453297Z-79254621/delivery/beibei_words` 执行。CI 在干净 Ubuntu runner 上重复静态检查、测试和 release APK 构建。

## 工具链

- Flutter 3.50.4 stable，Dart 3.14.4
- OpenJDK 17
- Android SDK Platform 36，Build Tools 35+
- Gradle Wrapper 9.5.0，Android Gradle Plugin 9.3.1

## 静态检查

```bash
flutter analyze
```

结果：`No issues found!`

## 自动化测试

```bash
flutter test --reporter expanded
```

共 14 项通过：

- `test/sm2_test.dart`：8 项。验证首记 1 天、第二次 6 天、EF 增长影响间隔、忘记重置及 EF 下限 1.3、非法评分拒绝、到期排序、连续签到、时长与计次汇总。
- `test/repository_test.dart`：4 项。使用真实 SQLite（`sqflite_common_ffi` 内存库）验证两本词书首次导入 161 条且再次启动幂等；坏数据整批回滚；学习—到期—复习—设置—统计—签到—重置全链路；本地账号盐哈希、错误密码拒绝、设置持久化。
- `test/app_widget_test.dart`：2 项。验证登录页品牌、本地账号说明与输入控件；验证主界面个性化问候、每日一词、学习/复习/签到入口与统计快照。

原始输出保存在运行记录目录的 `records/logs/flutter-analyze.log`、`flutter-test.log`。

## Android 构建校验

见同目录的 `records/logs/flutter-build-apk.log`、APK 校验报告和 GitHub Actions 运行链接。发布前检查：

1. release 模式 APK 存在且体积合理；
2. `aapt dump badging` 的包名 `com.beibei.beibei_words`、应用名“贝贝单词”、版本号正确；
3. `apksigner verify --verbose --print-certs` 证明 APK 签名链有效；
4. APK 内 ZIP 清单包含 `assets/flutter_assets/assets/words/cet4_high_freq.json` 与 `cet6_high_freq.json`；
5. SHA-256 与 GitHub Release 附件摘要一致。

> 当前开发机没有连接 Android 设备，因此真机手势巡检未计入自动化通过项；界面行为由 Widget 冒烟测试和源码审查覆盖，业务持久化使用真实 SQLite 引擎的集成测试覆盖。
