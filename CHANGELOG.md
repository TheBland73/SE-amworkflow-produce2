# Changelog

All notable changes follow [Keep a Changelog](https://keepachangelog.com/zh-CN/1.1.0/) and [Semantic Versioning](https://semver.org/).

## [1.0.0] - 2026-12-26

### Added

- 本地账号登录，首次使用自动建档，密码加盐哈希存储。
- 内置 CET-4 79 条、CET-6 82 条高频词 JSON，首次启动自动导入 SQLite。
- SM-2 间隔重复调度器、学习/复习队列、四档评分与下次到期预览。
- macOS 风格中文界面：登录、主界面每日一词、学习/复习、统计、设置。
- 每日签到、连续学习天数、累计学习时长与复习次数等统计。
- 14 项自动化测试：8 项 SM-2/统计纯逻辑、4 项 SQLite 仓库、2 项界面冒烟。
- GitHub Actions：PR 持续集成与版本标签触发的 Android Release 发布流水线。
