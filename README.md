# 贝贝单词（BeiBei Word）

面向安卓用户的背单词应用，使用 Flutter 实现，界面为 macOS 风格。应用内置 CET-4 高频词（2100 条）与 CET-6 高频词（2050 条）两本词书，首次启动自动从 Flutter assets 导入本地 SQLite 数据库，复习调度采用自研 SM-2 算法。

仓库地址：<https://github.com/TheBland73/SE-amworkflow-produce2>

## 功能

- **登录与头像**：输入 1~20 个字符的本地昵称，从 4 个内置头像中选择，偏好写入 `user_pref`。
- **启动门控**：`AppBootstrap` 负责打开数据库 → 清理悬挂会话 → 导入词书 → `READY`；失败可重试。
- **主界面**：每日展示一个单词（英文、音标、中文释义、例句），左下角学习入口、右下角复习入口，顶部签到按钮与连续签到天数，右上角设置入口。
- **学习与复习**：学习队列取 `NEW` / `LEARNING` 且受每日目标约束的词条；复习队列取 `next_review_at <= now` 的词条并按到期时间升序。作答经 `StudyService.answer` 在单个事务中写回 `study_word`、`review_log` 与 `study_event`，并推进 `NEW → LEARNING → REVIEWING → MASTERED` 状态机。
- **SM-2 调度**：`Sm2Scheduler.next` 按评分 0~5 更新 easeFactor（下限 1.3）、repetitions 与间隔天数（1 / 6 / `round(interval * EF)`，封顶 365 天）。
- **签到系统**：按本地自然日唯一签到，连续天数与最长连续天数统一由 `StreakCalculator.compute` 计算。
- **统计**：已背单词数、已复习单词数、累计背单词数、累计背单词时长（仅统计已结束会话，悬挂会话不计入）。
- **设置**：词书切换、每日目标（5~200）、昵称/头像、显示音标、深色模式开关；越界输入返回对应错误码且不落库。

## 工程结构

```
lib/
  main.dart                 # 应用入口 BeiBeiApp，启动 AppBootstrap
  core/                     # 错误码、日志、常量
  domain/                   # SM-2、ReviewState、StreakCalculator（纯 Dart）
  data/                     # SQLite 建表、模型、DAO、导入/清理入口
  services/                 # AppBootstrap、SeedImporter、StudyService 等
  widgets/                  # macOS 风格通用组件
  pages/                    # 登录 / 主界面 / 学习 / 复习 / 设置
assets/
  books/                    # CET-4 / CET-6 词书 JSON
  images/                   # 4 个内置头像
android/                    # Android 工程与图标资源
test/                       # 契约、领域、导入、统计、Widget 与集成测试
.github/workflows/          # CI 与 Release 工作流
scripts/verify_apk.sh       # APK 存在性、哈希与签名校验
docs/delivery.md            # 交付与验收证据
release/beibei-word-release.apk  # 交付用 release APK
```

## 常用命令

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
bash scripts/verify_apk.sh release/beibei-word-release.apk
```

构建产物位于 `build/app/outputs/flutter-apk/app-release.apk`，交付副本位于 `release/beibei-word-release.apk`。

## 词书数据

`assets/books/cet4_high_freq.json`（`bookId: cet4`，2100 词）与 `assets/books/cet6_high_freq.json`（`bookId: cet6`，2050 词）均遵循冻结 spec 的 schema：`bookId / bookName / level / version / words[]`，每条包含 `word / phonetic / meaning / sentence`，词条在词书内唯一。导入在单个 SQLite 事务内完成并写入 `app_meta.seed_imported = 1`，重复调用幂等。

## 文档

- 交付说明与验收证据：[docs/delivery.md](docs/delivery.md)
- CI：`.github/workflows/ci.yml`
- Release：`.github/workflows/release.yml`
