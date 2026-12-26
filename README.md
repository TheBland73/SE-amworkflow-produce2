# 贝贝单词 · Beibei Words

一款离线优先的 Android 背单词应用。用 Flutter 构建，把四六级高频词、学习与复习队列、SM-2 间隔重复、每日签到和连续学习统计装进一只手就能操作的中文界面。

界面借用 macOS 的克制与层次：暖灰纸面、白色圆角面板、柔和阴影和留白；主操作使用深色渐变卡片与蓝色强调色。所有设计组件均在应用内实现，不依赖付费字体或在线图片。

## 功能

- **本地账号与登录**：昵称 + 密码，首次使用时自动创建账号；密码加盐哈希后仅保存在设备，登录后保持会话。
- **两本内置词书**：CET-4 高频词 79 条、CET-6 高频词 82 条，含音标、释义与例句；JSON 打包在 APK 内，首次启动导入 SQLite，后续启动幂等。
- **每日一词**：根据本地日期和当前词书稳定选取，同一天重复打开不会变化。
- **学习机制**：每日新词目标可选 5 / 10 / 15 / 20；单词卡先回忆、再翻面查看答案，按 `忘记 / 模糊 / 记得 / 熟练` 四档评分。
- **SM-2 复习调度**：每次评分更新 EF、重复次数、间隔和下次到期时间；忘记会重置间隔并累计遗忘次数；到期词按时间优先排队。
- **签到与连续天数**：主界面签到，同日重复签到不会重复计数；跨日连续签到自动累计，连续天数以本地自然日计算。
- **统计**：累计学习时长、已学单词数、复习次数、总评分次数、连续签到天数；会话计时使用单调时钟，避免系统时间跳变影响时长。
- **设置**：切换词书、调整每日新词量、退出账号、二次确认清空学习记录。

> 这是单设备离线应用。账号用于本地多昵称隔离与学习数据归属，不提供云同步、找回密码或服务端认证；卸载应用会清除本地数据。

## 快速开始

环境：Flutter 3.50.4（Dart 3.14.4）、JDK 17、Android SDK Platform 36 / Build Tools 35+。首次运行需联网获取 Dart 包与 Gradle 依赖，应用运行本身不需要网络。

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

构建可安装的 release 模式 APK：

```bash
flutter build apk --release
```

产物位于 `build/app/outputs/flutter-apk/app-release.apk`。仓库的 Release 工作流会将它重命名为 `beibei-words-v<version>-android.apk` 并附上 SHA-256 校验值。

## 项目结构

```text
lib/
  main.dart                   应用启动、依赖装配、登录/主界面路由
  domain/                     纯 Dart：词条模型、SM-2、自然日与统计
  data/app_database.dart      SQLite 建表、事务、词书导入、学习与账号仓库
  state/app_state.dart        ChangeNotifier 应用状态与页面编排
  ui/theme/mac_theme.dart     macOS 风格色彩、字体层级与卡片样式
  ui/pages/                   登录、主页、学习/复习、统计、设置
assets/words/                 CET-4 / CET-6 高频词 JSON
test/                         SM-2、SQLite 仓库、界面冒烟测试
.github/workflows/            持续集成与标签发布
```

更细的数据流、SM-2 公式和隐私边界见 [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)；验证命令与结果见 [docs/TESTING.md](docs/TESTING.md)。

## 发布

目标仓库：[TheBland73/SE-amworkflow-produce2](https://github.com/TheBland73/SE-amworkflow-produce2)。发布由版本标签触发 GitHub Actions，在干净 runner 上重新执行静态检查、测试、release APK 构建、签名验证与校验值生成，再上传 GitHub Release。详细清单见 [docs/RELEASE_CHECKLIST.md](docs/RELEASE_CHECKLIST.md)。

## 已知边界

- 内置词表为面向四六级备考整理的高频精选，不是考试院官方完整词库；可在 `assets/words/` 中按相同字段扩充。
- 当前 Android release 构建采用 Flutter 模板的调试签名配置，适合直接侧载安装与验收；上架应用商店前应替换为受保护的正式发布签名。
- 登录是本地学习档案，不是联网账号系统。SM-2 调度在本地按到期时间自动计算，不依赖后台推送。

## 许可

[MIT](LICENSE)
