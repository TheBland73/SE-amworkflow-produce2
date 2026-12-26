import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';

import '../core/constants.dart';
import '../data/app_database.dart';
import '../data/dao/book_dao.dart';
import '../data/dao/pref_dao.dart';
import '../data/models/book.dart';
import '../services/study_service.dart';
import '../services/word_picker.dart';
import '../widgets/flip_word_card.dart';
import '../widgets/macos_button.dart';
import '../widgets/macos_card.dart';
import '../widgets/macos_scaffold.dart';

/// 复习页：复习入口流程。
///
/// 进入时开启学习会话（[StudyService.startSession]），按当前词书取出
/// `next_review_at <= now` 的已学词条（按 `next_review_at` 升序）；每次作答
/// 经 [StudyService.answer] 以 `fromReview: true` 调用 SM-2 并写回
/// `study_word` 与 `review_log`。对错只影响下次到期时间，不改变队列顺序。
/// 退出复习流程时调用 [StudyService.endSession] 结束会话。
class ReviewPage extends StatefulWidget {
  const ReviewPage({
    super.key,
    this.database,
    this.clock,
    this.onExit,
  });

  /// 可注入的数据库；为空时使用应用本地数据库 [AppDatabase]。
  final Database? database;

  /// 可注入的时钟；为空时使用 [DateTime.now]。
  final DateTime Function()? clock;

  /// 退出复习流程后的回调；为空时尝试返回上一路由。
  final VoidCallback? onExit;

  @override
  State<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<ReviewPage> {
  Database? _db;
  int? _sessionId;
  bool _sessionEnded = false;
  bool _loading = true;
  bool _answering = false;
  String? _error;
  String? _message;
  String _bookName = '';
  bool _showPhonetic = true;
  List<WordItem> _queue = const <WordItem>[];
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  @override
  void dispose() {
    unawaited(_endSession());
    super.dispose();
  }

  DateTime _now() => (widget.clock ?? DateTime.now)();

  Future<Database> _resolveDatabase() async {
    final Database? injected = widget.database;
    if (injected != null) {
      return injected;
    }
    return AppDatabase.instance.database;
  }

  Future<void> _bootstrap() async {
    try {
      final Database db = await _resolveDatabase();
      final DateTime now = _now();
      final String bookId = await PrefDao.getCurrentBook(db);
      final Book? book = await BookDao.getBook(db, bookId);
      final bool showPhonetic = await PrefDao.getShowPhonetic(db);
      final List<WordItem> queue = await WordPicker.pickReviewQueue(
        db,
        now: now,
        bookId: bookId,
      );
      final int sessionId = await StudyService.startSession(db, now);
      if (!mounted) {
        await StudyService.endSession(db, sessionId, _now());
        return;
      }
      setState(() {
        _db = db;
        _sessionId = sessionId;
        _loading = false;
        _error = null;
        _bookName = book?.bookName ?? _bookLabel(bookId);
        _showPhonetic = showPhonetic;
        _queue = queue;
        _index = 0;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _error = '加载失败：$error';
      });
    }
  }

  static String _bookLabel(String bookId) {
    if (bookId == AppConstants.bookCet4) {
      return 'CET-4 高频词';
    }
    if (bookId == AppConstants.bookCet6) {
      return 'CET-6 高频词';
    }
    return bookId;
  }

  int get _remainingCount {
    final int left = _queue.length - _index;
    return left < 0 ? 0 : left;
  }

  Future<void> _answer(int grade) async {
    if (_answering || _index >= _queue.length) {
      return;
    }
    final Database? db = _db;
    if (db == null) {
      return;
    }
    final WordItem item = _queue[_index];
    final int? wordId = item.wordId;
    if (wordId == null) {
      return;
    }
    setState(() {
      _answering = true;
      _message = null;
    });
    try {
      final StudyAnswerResult result = await StudyService.answer(
        db,
        wordId,
        grade,
        _now(),
        sessionId: _sessionId,
        fromReview: true,
      );
      if (!mounted) {
        return;
      }
      if (!result.success) {
        setState(() {
          _answering = false;
          _message = result.message ?? '保存失败';
        });
        return;
      }
      final DateTime? nextAt = result.schedule?.nextReviewAt;
      setState(() {
        _answering = false;
        _index += 1;
        _message = nextAt == null
            ? '已记录'
            : '已记录，下次复习：${_formatDateTime(nextAt)}';
      });
    } on ArgumentError catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _answering = false;
        _message = error.message?.toString() ?? '评分无效';
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _answering = false;
        _message = '保存失败：$error';
      });
    }
  }

  static String _formatDateTime(DateTime value) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${value.year}-${two(value.month)}-${two(value.day)} '
        '${two(value.hour)}:${two(value.minute)}';
  }

  Future<void> _endSession() async {
    final Database? db = _db;
    final int? sessionId = _sessionId;
    if (db == null || sessionId == null || _sessionEnded) {
      return;
    }
    _sessionEnded = true;
    try {
      await StudyService.endSession(db, sessionId, _now());
    } catch (_) {
      // 页面销毁阶段数据库可能已关闭，退出会话失败不影响界面。
    }
  }

  Future<void> _exit() async {
    await _endSession();
    if (!mounted) {
      return;
    }
    final VoidCallback? onExit = widget.onExit;
    if (onExit != null) {
      onExit();
      return;
    }
    final NavigatorState navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return MacosScaffold(
      key: const Key('review_page'),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 20, 6),
            child: Row(
              children: <Widget>[
                MacosButton(
                  key: const Key('review_exit_button'),
                  label: '退出',
                  icon: Icons.close,
                  style: MacosButtonStyle.ghost,
                  onPressed: _exit,
                ),
                const SizedBox(width: 8),
                Text(
                  '复习',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '待复习 $_remainingCount 个',
                    key: const Key('review_progress_text'),
                    textAlign: TextAlign.right,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: _buildBody(context)),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    if (_loading) {
      return Center(
        child: Text(
          '加载中…',
          key: const Key('review_loading'),
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Text(
            _error!,
            key: const Key('review_error'),
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
        ),
      );
    }
    if (_queue.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              '暂无待复习单词',
              key: const Key('review_empty_text'),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            MacosButton(
              key: const Key('review_empty_exit_button'),
              label: '返回',
              style: MacosButtonStyle.secondary,
              onPressed: _exit,
            ),
          ],
        ),
      );
    }
    if (_index >= _queue.length) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.check_circle_outline,
              size: 48,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(
              '本轮复习完成',
              key: const Key('review_finished_text'),
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            MacosButton(
              key: const Key('review_done_button'),
              label: '完成并退出',
              onPressed: _exit,
            ),
          ],
        ),
      );
    }

    final WordItem current = _queue[_index];
    final String wordText = current.word.word;
    final String phonetic = current.word.phonetic;
    final String meaning = current.word.meaning;
    final String sentence = current.word.sentence;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                '今日复习 · $_bookName',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${_index + 1} / ${_queue.length}',
                key: const Key('review_queue_text'),
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              FlipWordCard(
                key: ValueKey<String>(
                  'review_flip_${current.wordId ?? _index}_$_index',
                ),
                front: _WordFace(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        wordText,
                        key: const Key('review_word_text'),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.displaySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                          fontFamily: 'serif',
                        ),
                      ),
                      if (_showPhonetic && phonetic.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 8),
                        Text(
                          phonetic,
                          key: const Key('review_phonetic_text'),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      Text(
                        '点击卡片查看释义',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                back: _WordFace(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        meaning,
                        key: const Key('review_meaning_text'),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (sentence.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 12),
                        Text(
                          sentence,
                          key: const Key('review_sentence_text'),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: <Widget>[
                  MacosButton(
                    key: const Key('review_grade_forget'),
                    label: '忘记',
                    style: MacosButtonStyle.secondary,
                    onPressed: _answering
                        ? null
                        : () => _answer(StudyService.gradeForget),
                  ),
                  MacosButton(
                    key: const Key('review_grade_fuzzy'),
                    label: '模糊',
                    style: MacosButtonStyle.secondary,
                    onPressed: _answering
                        ? null
                        : () => _answer(StudyService.gradeFuzzy),
                  ),
                  MacosButton(
                    key: const Key('review_grade_know'),
                    label: '知道',
                    onPressed: _answering
                        ? null
                        : () => _answer(StudyService.gradeKnow),
                  ),
                ],
              ),
              if (_message != null) ...<Widget>[
                const SizedBox(height: 12),
                Text(
                  _message!,
                  key: const Key('review_message'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _WordFace extends StatelessWidget {
  const _WordFace({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MacosCard(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      child: Center(child: child),
    );
  }
}
