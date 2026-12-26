# 架构与算法

## 分层

```text
Widgets (login / home / study / stats / settings)
                 │ 读取快照、调用意图
                 ▼
AppState (ChangeNotifier) ── 学习队列、今日一词、会话状态
                 │
                 ▼
WordRepository ── 业务事务：学习记录、调度入库、签到、账号
                 │
                 ▼
AppDatabase ── SQLite 表结构 + JSON 词书首次导入

sm2.dart / day_key.dart / models.dart ── 无 I/O 的确定性领域逻辑
```

页面不直接拼 SQL；仓库不依赖 BuildContext；SM-2 不依赖 Flutter，因此可在普通 Dart 测试里验证公式。`AppState` 持有 `WordRepository` 并暴露不可变快照；每次登录、签到、评分和设置变化后刷新统计、待复习数量与当日进度。

## 本地数据模型

| 表 | 关键字段 | 作用 |
| --- | --- | --- |
| `words` | id, book_code, word, phonetic, definition, example | 内置词书，多词书按 `(book_code, word)` 去重 |
| `progress` | word_id, repetitions, interval_days, ease, due_ms, last_review_ms, first_learned_ms, lapses | 每个单词的 SM-2 状态，`word_id` 主键 |
| `events` | word_id, kind, quality, duration_ms, ended_ms | 学习/复习事件流，用去重词数计算已学、复习次数与累计时长 |
| `signins` | day_key | 每天至多一条签到记录 |
| `settings` | key, value | 选中词书、每日目标等设备偏好 |
| `users` | id, nickname, password_hash, salt, created_ms | 本机多昵称与加盐密码摘要 |

词书导入在单个事务内校验所有条目（非空词形、释义、例句，缺字段整批回滚），使用 `INSERT OR IGNORE` 保证重启幂等。学习评分也在事务中同时更新 `progress` 和追加 `events`，避免统计与调度分叉。

## SM-2 调度

评分 `q ∈ {1, 3, 4, 5}` 对应忘记、模糊、记得、熟练；算法本身接受 0–5 并拒绝越界值。每次评分按 SuperMemo SM-2 更新：

```text
EF' = max(1.3, EF + (0.1 - (5-q) * (0.08 + (5-q) * 0.02)))

q < 3:  repetitions = 0, interval = 1 天, lapses += 1
q >= 3 且 repetitions = 0: repetitions = 1, interval = 1 天
q >= 3 且 repetitions = 1: repetitions = 2, interval = 6 天
q >= 3 且 repetitions >= 2: repetitions += 1, interval = round(旧间隔 × EF')

due = 本次评分时间 + interval 天
```

首次学习记录 `first_learned_ms`，后续复习保留。已到期队列只包含 `due_ms <= now` 的记录，以 `(due_ms, word_id)` 排序。评审用的 EF 初始值 2.5。

## 每日一词、签到与计时

- 日期键取本地时间 `yyyy-mm-dd`，不按 UTC 切日。
- 每日一词使用 `sha-ish` 稳定整数滚动 `(h*31+c)` 对当前词书取模；同样的本地日期与词书总是命中同一词条。
- 连续天数从今天（若今天尚未签到，则从昨天）向前逐日回看，遇到断档归零。
- 学习页用 `Stopwatch` 计时，评分落库后停止并重置；事件只累计正值时长，系统墙钟用于调度而非计时。

## 账号与隐私边界

首次用某昵称登录会生成随机 16 字节盐，保存 `sha256(salt:password)`；后续同昵称必须匹配密码。此设计只用于离线学习档案的本地隔离，不是服务端身份认证。应用不申请网络权限，不集成分析、广告或第三方登录；卸载即清除所有数据。

## 界面原则

暖灰背景承载白色圆角卡片，正文使用深墨色，低层级信息使用灰蓝色；蓝色用于主操作，橙色/绿色用于进度与学习状态。主页左手学习、右手复习，中心是当日一词和签到卡。学习页先展示词形与音标，翻面才揭示释义与例句，评分按钮仅在揭示后出现，降低“看答案就以为会了”的假熟练。
