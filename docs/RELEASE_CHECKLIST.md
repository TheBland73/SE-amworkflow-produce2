# Release 清单

## 代码与质量门槛

- [x] Flutter 工程、Android 宿主与资源声明完整。
- [x] 全部 Dart 源码位于 `lib/`，SM-2 为纯 Dart 可测试实现。
- [x] CET-4 / CET-6 高频词 JSON 打包为 Flutter assets。
- [x] `flutter analyze` 无问题。
- [x] 14 项自动化测试通过，其中 SQLite 使用真实引擎。
- [ ] GitHub Actions CI 在 PR 上通过。

## 交付流程

- [ ] 至少 5 个独立 PR 依次合并到 `main`，每个 PR 含多个有意义 commit。
- [ ] 版本标签 `v1.0.0` 触发的 Release workflow 成功。
- [ ] GitHub Release 附有可安装的 APK、SHA-256 与发布说明。
- [ ] 从 Release 下载 APK 后本地校验签名、包名、版本、内置词书与哈希一致。

## 发布说明

- 应用名称：贝贝单词
- 版本：1.0.0
- 平台：Android（release 模式，通用 APK）
- 目标仓库：https://github.com/TheBland73/SE-amworkflow-produce2
- 签名：Flutter 模板 release 构建默认使用调试密钥签名，可安装验收；应用商店发布前需配置正式 keystore。
- 数据：完全离线；内置 CET-4/CET-6 高频精选词，非官方完整词表。
