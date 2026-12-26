# 贝贝单词 · 交付说明（T1.5 集成与发布）

## 1. 交付概览

| 项 | 值 |
|---|---|
| 应用名称 | 贝贝单词（`com.beibei.word`） |
| 技术栈 | Flutter 3.50.4 / Dart 3.14.4，SQLite（sqflite / sqflite_common_ffi） |
| 入口 | `lib/main.dart` → `BeiBeiApp` → `LoginPage`；启动即运行 `AppBootstrap` |
| 词书 | CET-4 高频词 2100 条、CET-6 高频词 2050 条（`assets/books/*.json`） |
| 头像 | `assets/images/avatar_1.png` ~ `avatar_4.png`（256×256 原创吉祥物头像） |
| 应用图标 | 自定义蓝色书本图标，已写入 `android/app/src/main/res/mipmap-*/ic_launcher.png` |
| 交付 APK | `release/beibei-word-release.apk` |
| APK 大小 | 49,248,789 字节（约 47.0 MB） |
| APK SHA-256 | `a031e9e69c77e63e5ec03310b9985f9ea7bdd5fca4d46588991958dc3c1e571f` |
| 签名 | APK Signature Scheme v2 验证通过（本地/CI 使用 debug keystore，正式上架请替换为自有发布 keystore） |

## 2. 集成接线内容

- **启动门控真实接入**：`main()` 创建 `AppBootstrap`，`BeiBeiApp` 启动时调用 `bootstrap.run()`；`AppBootstrap` 复用进行中的 Future，保证并发调用都等待到 `READY`/`FAILED`。`LoginPage` 提交前等待门控就绪，`FAILED` 时展示 `login_gate_error` 与 `login_retry_button` 重试按钮，`READY` 后才写入偏好并进入主界面。
- **主界面导航真实接入**：`LoginPage` 以 `selfNavigate: true` 进入 `HomePage`；主界面左下「学习」进入 `StudyPage`、右下「复习」进入 `ReviewPage`、右上「设置」进入 `SettingsPage`，返回后自动重新读取词书、偏好、签到与当日单词。未注入回调且未开启导航时保留占位提示，兼容既有 Widget 测试。
- **词书扩量**：`assets/books/cet4_high_freq.json` 由 12 条扩至 2100 条，`assets/books/cet6_high_freq.json` 由 12 条扩至 2050 条；字段完整（英文、音标、中文释义、例句），词条唯一，JSON schema 通过校验。
- **Android 工程补全**：补齐 Gradle Wrapper、根 `build.gradle.kts`、`settings.gradle.kts`、`MainActivity.kt`、res 资源与自定义应用图标；应用标签为「贝贝单词」，applicationId 为 `com.beibei.word`。
- **CI / Release / 校验脚本**：`.github/workflows/ci.yml` 执行 `flutter pub get`、`flutter analyze`、`flutter test` 与词书 JSON 校验；`.github/workflows/release.yml` 额外执行 `flutter build apk --release`、复制到固定路径、`scripts/verify_apk.sh` 校验并上传产物；`scripts/verify_apk.sh` 输出文件大小、SHA-256 与 `apksigner verify --verbose --print-certs` 结果。
- **集成测试**：新增 `test/integration/app_wiring_test.dart`，覆盖 `AppBootstrap` 清理悬挂会话 + 导入两本词书进入 READY、登录等待门控后进入主界面，以及主界面真实进入学习（作答落库、退出结束会话）/复习/设置页并返回。

## 3. PR 拆分与提交说明

原始需求要求按五个可独立审查的 PR 分阶段交付，每个 PR 内按可审查改动拆成多次 commit：

| PR | 范围 | 主要文件 | 对应任务/TC |
|---|---|---|---|
| PR1 | 初始化工程、核心层、数据库与 DAO、导入与清理服务 | `pubspec.yaml`、`analysis_options.yaml`、`android/**`、`assets/books/*.json`（最小样本）、`assets/images/avatar_*.png`、`lib/main.dart`、`lib/core/**`、`lib/data/**`、`lib/services/app_bootstrap.dart`、`lib/services/seed_importer.dart`、`lib/services/startup_cleaner.dart`、`test/smoke_test.dart`、`test/contract/**`、`test/import/**` | T1.1；TC-01、TC-05、TC-06 |
| PR2 | 数据层完善与 SM-2 调度器 | `lib/domain/**`、`lib/data/**`、`test/domain/**` | T1.2；TC-02、TC-03 |
| PR3 | macOS 风格组件、登录页与主界面签到 | `lib/widgets/macos_*.dart`、`lib/widgets/flip_word_card.dart`、`lib/pages/login_page.dart`、`lib/pages/home_page.dart`、`lib/services/sign_service.dart`、`test/widget/login_page_test.dart`、`test/widget/home_page_test.dart` | T1.3；签到集成 |
| PR4 | 学习/复习流程、统计与设置 | `lib/services/study_service.dart`、`lib/services/stats_service.dart`、`lib/services/word_picker.dart`、`lib/widgets/stats_panel.dart`、`lib/pages/study_page.dart`、`lib/pages/review_page.dart`、`lib/pages/settings_page.dart`、`test/stats/**`、`test/widget/settings_page_test.dart` | T1.4；TC-04、TC-06 |
| PR5 | 集成、词书扩量、CI/Release 与 APK 交付 | `lib/main.dart`、`lib/services/app_bootstrap.dart`、`lib/pages/login_page.dart`、`lib/pages/home_page.dart`、`lib/domain/sm2_scheduler.dart`、`lib/domain/review_state.dart`、`lib/domain/streak_calculator.dart`、`lib/data/**`、`android/**`、`assets/**`、`.github/workflows/**`、`scripts/verify_apk.sh`、`docs/delivery.md`、`README.md`、`test/integration/app_wiring_test.dart`、`release/beibei-word-release.apk` | T1.5；全部 TC 复验 |

同一仓库内按 `feat/t1.1-bootstrap-data`、`feat/t1.2-sm2-domain`、`feat/t1.3-home-sign`、`feat/t1.4-study-review-stats`、`feat/t1.5-integration-release` 分支分别提交独立 PR；每个 PR 内按「实现 → 测试 → 文档/配置」拆成多次可审查 commit。

## 4. 验收证据（真实执行记录，2026-12-27）

### 4.1 静态分析

```text
$ flutter analyze
Analyzing T1.5-a1-N_code...
No issues found! (ran in 1.8s)
exit code: 0
```

### 4.2 全量测试

```text
$ flutter test --reporter expanded
...
00:20 +65: test/widget/settings_page_test.dart: 偏好开关持久化：显示音标与深色模式
00:20 +65: test/widget/settings_page_test.dart: 返回按钮触发 onExit 回调
00:21 +66: All tests passed!
exit code: 0
```

测试总数 66，全部通过（含契约、领域、导入、统计、Widget 与集成接线测试）。

### 4.3 Release APK 构建

```text
$ flutter build apk --release
Running Gradle task 'assembleRelease'...
Font asset "MaterialIcons-Regular.otf" was tree-shaken, reducing it from 1645184 to 2652 bytes (99.8% reduction).
Running Gradle task 'assembleRelease'...                            8.9s
√ Built build\app\outputs\flutter-apk\app-release.apk (47.0MB)
exit code: 0
```

### 4.4 APK 复制与签名校验

```text
$ cp build/app/outputs/flutter-apk/app-release.apk release/beibei-word-release.apk
$ bash scripts/verify_apk.sh release/beibei-word-release.apk
APK: release/beibei-word-release.apk
SIZE_BYTES: 49248789
SHA256: a031e9e69c77e63e5ec03310b9985f9ea7bdd5fca4d46588991958dc3c1e571f
APKSIGNER: /d/Android/SDK/build-tools/36.1.0/apksigner.bat
Verifies
Verified using v1 scheme (JAR signing): false
Verified using v2 scheme (APK Signature Scheme v2): true
Verified using v3 scheme (APK Signature Scheme v3): false
Verified using v3.1 scheme (APK Signature Scheme v3.1): false
Verified using v4 scheme (APK Signature Scheme v4): false
Verified for SourceStamp: false
Number of signers: 1
Signer #1 certificate DN: C=US, O=Android, CN=Android Debug
Signer #1 certificate SHA-256 digest: ade95487a1f2794c9408091ece574a529918eb999d7edadeecab0ef62cc5d9d7
Signer #1 key algorithm: RSA
Signer #1 key size (bits): 2048
Signer #1 public key SHA-256 digest: 1d86fd458c4b83d41fe1ccd9d42e8713bb4db89d31b6fa597e748ae7d52f514e
APK_SIGNATURE_VERIFIED: OK
exit code: 0
```

### 4.5 APK 元数据与内置资源检查

```text
$ aapt dump badging release/beibei-word-release.apk | head
package: name='com.beibei.word' versionCode='1' versionName='1.0.0' platformBuildVersionName='16' platformBuildVersionCode='36' compileSdkVersion='36'
sdkVersion:'24'
targetSdkVersion:'36'
application-label:'贝贝单词'
application: label='贝贝单词' icon='res/9w.png'
launchable-activity: name='com.beibei.word.MainActivity' label='' icon=''

$ unzip -l release/beibei-word-release.apk | grep -E "assets/flutter_assets/assets|libapp"
  5047256  lib/arm64-v8a/libapp.so
  5587528  lib/armeabi-v7a/libapp.so
  5243864  lib/x86_64/libapp.so
   287742  assets/flutter_assets/assets/books/cet4_high_freq.json
   283122  assets/flutter_assets/assets/books/cet6_high_freq.json
```

APK 内含三种 ABI 的 release 引擎产物与完整词书资源。

## 5. 冻结测试用例回归映射

| 用例 | 覆盖位置 | 结果 |
|---|---|---|
| TC-01 词书首次导入与二次幂等 | `test/import/seed_import_test.dart`、`test/integration/app_wiring_test.dart` | 通过；首次导入 2 本 / 4150 词，二次 `booksImported=0`、`wordsImported=0` |
| TC-02 SM-2 调度与越界参数异常 | `test/domain/sm2_scheduler_test.dart` | 通过 |
| TC-03 连续天数计算与签到写入 | `test/domain/streak_calculator_test.dart`、`test/widget/home_page_test.dart` | 通过 |
| TC-04 四项统计口径一致性 | `test/contract/stats_contract_test.dart`、`test/stats/stats_summary_test.dart` | 通过 |
| TC-05 悬挂会话清理与不存在会话结束 | `test/contract/stats_contract_test.dart`、`test/integration/app_wiring_test.dart` | 通过 |
| TC-06 每日目标与词书切换校验 | `test/contract/pref_contract_test.dart`、`test/widget/settings_page_test.dart` | 通过 |
