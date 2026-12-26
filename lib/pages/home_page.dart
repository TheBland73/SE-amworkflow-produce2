import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';

import '../core/constants.dart';
import '../data/app_database.dart';
import '../data/dao/book_dao.dart';
import '../data/dao/pref_dao.dart';
import '../data/dao/study_dao.dart';
import '../data/dao/word_dao.dart';
import '../data/models/book.dart';
import '../data/models/study_word.dart';
import '../data/models/word.dart';
import '../domain/streak_calculator.dart';
import '../services/sign_service.dart';
import '../widgets/macos_button.dart';
import '../widgets/macos_card.dart';
import '../widgets/macos_scaffold.dart';
import 'review_page.dart';
import 'settings_page.dart';
import 'study_page.dart';

/// 主界面：中部展示当天单词，左下角学习入口、右下角复习入口，
/// 顶部提供签到按钮与连续签到天数文本。
class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    this.database,
    this.clock,
    this.onStudy,
    this.onReview,
    this.selfNavigate = false,
  });

  /// 可注入的数据库；为空时使用应用本地数据库 [AppDatabase]。
  final Database? database;

  /// 可注入的时钟；为空时使用 [DateTime.now]。
  final DateTime Function()? clock;

  /// 学习入口点击回调；为空时给出占位提示，由后续流程接线。
  final VoidCallback? onStudy;

  /// 复习入口点击回调；为空时给出占位提示，由后续流程接线。
  final VoidCallback? onReview;

  /// 真实应用接线：为 true 时学习/复习入口直接进入 [StudyPage] /
  /// [ReviewPage]，返回后刷新主界面数据。
  final bool selfNavigate;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _DailyWord {
  const _DailyWord.word(this.word) : placeholder = null;

  const _DailyWord.placeholder(this.placeholder) : word = null;

  final Word? word;
  final String? placeholder;
}

class _HomePageState extends State<HomePage> {
  bool _loading = true;
  String? _loadError;
  String? _bookName;
  String _nickname = '';
  String _avatarId = AppConstants.avatarIds.first;
  bool _showPhonetic = true;
  Word? _dailyWord;
  String? _dailyPlaceholder;
  StreakResult _streak = const StreakResult(
    todaySigned: false,
    currentStreak: 0,
    longestStreak: 0,
  );
  bool _signing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  DateTime _now() => (widget.clock ?? DateTime.now)();

  Future<Database> _resolveDatabase() async {
    final Database? injected = widget.database;
    if (injected != null) {
      return injected;
    }
    return AppDatabase.instance.database;
  }

  Future<void> _load() async {
    try {
      final Database db = await _resolveDatabase();
      final DateTime now = _now();
      final String bookId = await PrefDao.getCurrentBook(db);
      final Book? book = await BookDao.getBook(db, bookId);
      final String nickname = await PrefDao.getNickname(db);
      final String avatarId = await PrefDao.getAvatarId(db);
      final bool showPhonetic = await PrefDao.getShowPhonetic(db);
      final StreakResult streak = await SignService.getStreak(db, now);
      final _DailyWord daily = await _resolveDailyWord(db, now, bookId);
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _loadError = null;
        _bookName = book?.bookName ?? bookId;
        _nickname = nickname;
        _avatarId = avatarId;
        _showPhonetic = showPhonetic;
        _streak = streak;
        _dailyWord = daily.word;
        _dailyPlaceholder = daily.placeholder;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _loadError = '加载失败：$error';
      });
    }
  }

  /// 当日单词选取规则：
  /// 1. 当天已缓存且仍属于当前词书 → 沿用；
  /// 2. 否则在当前词书未掌握（非 MASTERED）词条中按日期序数确定；
  /// 3. 全部 MASTERED → 回退到当日最近一条已学词条；
  /// 4. 仍无 → 展示「今日词库已学完」。
  Future<_DailyWord> _resolveDailyWord(
    DatabaseExecutor db,
    DateTime now,
    String bookId,
  ) async {
    final List<Word> words = await WordDao.getWordsByBook(db, bookId);
    if (words.isEmpty) {
      return const _DailyWord.placeholder('暂无单词');
    }
    final List<StudyWord> studies = await StudyDao.listByBook(db, bookId);
    final Map<int, StudyWord> studyByWordId = <int, StudyWord>{
      for (final StudyWord study in studies) study.wordId: study,
    };
    final String today = localDayKey(now);
    final String? cachedDate = await PrefDao.getLastDailyWordDate(db);
    final int? cachedId = await PrefDao.getLastDailyWordId(db);
    if (cachedDate == today && cachedId != null) {
      for (final Word word in words) {
        if (word.id == cachedId) {
          return _DailyWord.word(word);
        }
      }
    }

    final List<Word> candidates = words.where((Word word) {
      final StudyWord? study = studyByWordId[word.id];
      return study == null || study.status != AppConstants.statusMastered;
    }).toList(growable: false);

    Word? picked;
    if (candidates.isNotEmpty) {
      final int ordinal = _dayOrdinal(now);
      picked = candidates[ordinal % candidates.length];
    } else {
      StudyWord? latest;
      DateTime? latestAt;
      for (final StudyWord study in studies) {
        final DateTime? at = study.learnedAt ?? study.lastReviewedAt;
        if (at == null || localDayKey(at) != today) {
          continue;
        }
        if (latestAt == null || at.isAfter(latestAt)) {
          latestAt = at;
          latest = study;
        }
      }
      if (latest != null) {
        for (final Word word in words) {
          if (word.id == latest.wordId) {
            picked = word;
            break;
          }
        }
      }
      if (picked == null) {
        return const _DailyWord.placeholder('今日词库已学完');
      }
    }

    final Word selected = picked;
    final int? selectedId = selected.id;
    if (selectedId != null) {
      await PrefDao.setLastDailyWord(db, date: today, wordId: selectedId);
    }
    return _DailyWord.word(selected);
  }

  static int _dayOrdinal(DateTime now) {
    final DateTime day = DateTime.utc(now.year, now.month, now.day);
    return day.difference(DateTime.utc(1970, 1, 1)).inDays;
  }

  Future<void> _onSignIn() async {
    if (_signing) {
      return;
    }
    setState(() {
      _signing = true;
    });
    try {
      final Database db = await _resolveDatabase();
      final SignServiceResult result = await SignService.signToday(db, _now());
      if (!mounted) {
        return;
      }
      setState(() {
        _signing = false;
        _streak = result.streak;
      });
      final String message;
      if (!result.success) {
        message = result.message ?? '签到失败';
      } else if (result.alreadySigned) {
        message = '今日已签到，已连续签到 ${result.streak.currentStreak} 天';
      } else {
        message = '签到成功，已连续签到 ${result.streak.currentStreak} 天';
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _signing = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('签到失败：$error')),
      );
    }
  }

  Future<void> _openStudy() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => StudyPage(
          database: widget.database,
          clock: widget.clock,
        ),
      ),
    );
    if (mounted) {
      await _load();
    }
  }

  Future<void> _openReview() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => ReviewPage(
          database: widget.database,
          clock: widget.clock,
        ),
      ),
    );
    if (mounted) {
      await _load();
    }
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => SettingsPage(
          database: widget.database,
          clock: widget.clock,
        ),
      ),
    );
    if (mounted) {
      await _load();
    }
  }

  void _handleStudy() {
    final VoidCallback? callback = widget.onStudy;
    if (callback != null) {
      callback();
      return;
    }
    if (widget.selfNavigate) {
      _openStudy();
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('学习入口已就绪，学习流程将在后续接入')),
    );
  }

  void _handleReview() {
    final VoidCallback? callback = widget.onReview;
    if (callback != null) {
      callback();
      return;
    }
    if (widget.selfNavigate) {
      _openReview();
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('复习入口已就绪，复习流程将在后续接入')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MacosScaffold(
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: _buildHeader(context),
          ),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: _buildDailyWordSection(context),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                MacosButton(
                  key: const Key('home_study_button'),
                  label: '学习',
                  icon: Icons.menu_book_outlined,
                  onPressed: _handleStudy,
                ),
                MacosButton(
                  key: const Key('home_review_button'),
                  label: '复习',
                  icon: Icons.refresh,
                  style: MacosButtonStyle.secondary,
                  onPressed: _handleReview,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String greeting = _nickname.isEmpty ? AppConstants.appName : '你好，$_nickname';
    return Row(
      children: <Widget>[
        ClipOval(
          child: Image.asset(
            'assets/images/avatar_$_avatarId.png',
            width: 44,
            height: 44,
            fit: BoxFit.cover,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                greeting,
                key: const Key('home_greeting_text'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '已连续签到 ${_streak.currentStreak} 天 · 最长 ${_streak.longestStreak} 天',
                key: const Key('home_streak_text'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        MacosButton(
          key: const Key('home_settings_button'),
          label: '设置',
          icon: Icons.settings_outlined,
          style: MacosButtonStyle.ghost,
          onPressed: _openSettings,
        ),
        const SizedBox(width: 4),
        MacosButton(
          key: const Key('home_sign_in_button'),
          label: _streak.todaySigned ? '今日已签到' : '签到',
          icon: Icons.event_available_outlined,
          onPressed: _signing ? null : _onSignIn,
        ),
      ],
    );
  }

  Widget _buildDailyWordSection(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    if (_loading) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Center(
          child: Text(
            '加载中…',
            key: const Key('daily_word_loading'),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }
    if (_loadError != null) {
      return MacosCard(
        child: Text(
          _loadError!,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.error,
          ),
        ),
      );
    }

    final Word? word = _dailyWord;
    if (word == null) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            '今日单词',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          MacosCard(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
            child: Text(
              _dailyPlaceholder ?? '今日词库已学完',
              key: const Key('daily_word_placeholder'),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          '今日单词',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          _bookName ?? '',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 14),
        MacosCard(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                word.word,
                key: const Key('daily_word_text'),
                textAlign: TextAlign.center,
                style: theme.textTheme.displaySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                  fontFamily: 'serif',
                ),
              ),
              if (_showPhonetic && word.phonetic.isNotEmpty) ...<Widget>[
                const SizedBox(height: 8),
                Text(
                  word.phonetic,
                  key: const Key('daily_word_phonetic'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Container(height: 1, color: const Color(0xFFE8E8ED)),
              const SizedBox(height: 16),
              Text(
                word.meaning,
                key: const Key('daily_word_meaning'),
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (word.sentence.isNotEmpty) ...<Widget>[
                const SizedBox(height: 12),
                Text(
                  word.sentence,
                  key: const Key('daily_word_sentence'),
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
      ],
    );
  }
}
