import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';

import '../core/app_error.dart';
import '../core/constants.dart';
import '../data/app_database.dart';
import '../data/dao/book_dao.dart';
import '../data/dao/pref_dao.dart';
import '../data/models/book.dart';
import '../widgets/macos_button.dart';
import '../widgets/macos_card.dart';
import '../widgets/macos_scaffold.dart';
import '../widgets/macos_text_field.dart';
import '../widgets/stats_panel.dart';

/// 设置页：词书选择、每日学习目标（5~200）、昵称/头像、显示偏好与统计面板。
///
/// 所有设置项经 [PrefDao] 持久化到 `app_meta` / `user_pref`：
/// - 每日目标越界返回 `E_INVALID_DAILY_GOAL`，不落库并恢复原值；
/// - 切换不存在的词书返回 `E_BOOK_NOT_FOUND`，当前词书保持不变；
/// - 统计面板通过 [StatsPanel] 读取服务层统计口径。
class SettingsPage extends StatefulWidget {
  const SettingsPage({
    super.key,
    this.database,
    this.clock,
    this.availableBookIds = AppConstants.bookIds,
    this.onExit,
  });

  /// 可注入的数据库；为空时使用应用本地数据库 [AppDatabase]。
  final Database? database;

  /// 可注入的时钟；为空时使用 [DateTime.now]。
  final DateTime Function()? clock;

  /// 可选词书列表；默认内置两本词书（cet4 / cet6）。
  final List<String> availableBookIds;

  /// 返回上一页的回调；为空时尝试返回上一路由。
  final VoidCallback? onExit;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final TextEditingController _goalController = TextEditingController();
  final TextEditingController _nicknameController = TextEditingController();

  Database? _db;
  bool _loading = true;
  bool _savingGoal = false;
  String? _loadError;
  String? _message;
  String? _bookError;
  String? _goalError;
  String? _nicknameError;

  String _currentBook = AppConstants.bookCet4;
  String _bookName = '';
  int _dailyGoal = AppConstants.defaultDailyGoal;
  String _nickname = '';
  String _avatarId = AppConstants.avatarIds.first;
  bool _showPhonetic = true;
  bool _darkMode = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _goalController.dispose();
    _nicknameController.dispose();
    super.dispose();
  }

  Future<Database> _resolveDatabase() async {
    final Database? injected = widget.database;
    if (injected != null) {
      return injected;
    }
    return AppDatabase.instance.database;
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

  Future<void> _load() async {
    try {
      final Database db = await _resolveDatabase();
      final String bookId = await PrefDao.getCurrentBook(db);
      final Book? book = await BookDao.getBook(db, bookId);
      final int dailyGoal = await PrefDao.getDailyGoal(db);
      final String nickname = await PrefDao.getNickname(db);
      final String avatarId = await PrefDao.getAvatarId(db);
      final bool showPhonetic = await PrefDao.getShowPhonetic(db);
      final bool darkMode = await PrefDao.getDarkMode(db);
      if (!mounted) {
        return;
      }
      _goalController.text = '$dailyGoal';
      _nicknameController.text = nickname;
      setState(() {
        _db = db;
        _loading = false;
        _loadError = null;
        _currentBook = bookId;
        _bookName = book?.bookName ?? _bookLabel(bookId);
        _dailyGoal = dailyGoal;
        _nickname = nickname;
        _avatarId = avatarId;
        _showPhonetic = showPhonetic;
        _darkMode = darkMode;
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

  Future<void> _selectBook(String bookId) async {
    final Database? db = _db;
    if (db == null || bookId == _currentBook) {
      return;
    }
    final String previousBook = _currentBook;
    final String previousName = _bookName;
    setState(() {
      _bookError = null;
      _message = null;
      _currentBook = bookId;
      _bookName = _bookLabel(bookId);
    });
    final AppResult result = await PrefDao.setCurrentBook(db, bookId);
    if (!mounted) {
      return;
    }
    if (!result.success) {
      // 切换失败：回滚到原词书并提示。
      setState(() {
        _currentBook = previousBook;
        _bookName = previousName;
        _bookError = result.message ?? ErrorCodes.messageOf(result.errorCode);
      });
      return;
    }
    final Book? book = await BookDao.getBook(db, bookId);
    if (!mounted) {
      return;
    }
    setState(() {
      _currentBook = bookId;
      _bookName = book?.bookName ?? _bookLabel(bookId);
      _bookError = null;
      _message = '已切换到 $_bookName';
    });
  }

  Future<void> _saveDailyGoal() async {
    final Database? db = _db;
    if (db == null || _savingGoal) {
      return;
    }
    final String raw = _goalController.text.trim();
    final int? parsed = int.tryParse(raw);
    if (parsed == null) {
      setState(() {
        _goalError = '每日学习目标需为整数（5~200）';
        _goalController.text = '$_dailyGoal';
      });
      return;
    }
    setState(() {
      _savingGoal = true;
      _goalError = null;
      _message = null;
    });
    final AppResult result = await PrefDao.setDailyGoal(db, parsed);
    if (!mounted) {
      return;
    }
    if (!result.success) {
      setState(() {
        _savingGoal = false;
        _goalError = result.message ?? ErrorCodes.messageOf(result.errorCode);
        _goalController.text = '$_dailyGoal';
      });
      return;
    }
    setState(() {
      _savingGoal = false;
      _dailyGoal = parsed;
      _goalController.text = '$parsed';
      _goalError = null;
      _message = '每日学习目标已保存';
    });
  }

  Future<void> _saveNickname() async {
    final Database? db = _db;
    if (db == null) {
      return;
    }
    final String raw = _nicknameController.text.trim();
    final AppResult result = await PrefDao.setNickname(db, raw);
    if (!mounted) {
      return;
    }
    if (!result.success) {
      setState(() {
        _nicknameError =
            result.message ?? ErrorCodes.messageOf(result.errorCode);
      });
      return;
    }
    setState(() {
      _nickname = raw;
      _nicknameController.text = raw;
      _nicknameError = null;
      _message = '昵称已保存';
    });
  }

  Future<void> _selectAvatar(String avatarId) async {
    final Database? db = _db;
    if (db == null) {
      return;
    }
    final AppResult result = await PrefDao.setAvatarId(db, avatarId);
    if (!mounted) {
      return;
    }
    if (!result.success) {
      setState(() {
        _message = result.message ?? ErrorCodes.messageOf(result.errorCode);
      });
      return;
    }
    setState(() {
      _avatarId = avatarId;
      _message = '头像已更新';
    });
  }

  Future<void> _toggleShowPhonetic(bool enabled) async {
    final Database? db = _db;
    if (db == null) {
      return;
    }
    await PrefDao.setShowPhonetic(db, enabled: enabled);
    if (!mounted) {
      return;
    }
    setState(() {
      _showPhonetic = enabled;
      _message = enabled ? '已开启音标显示' : '已关闭音标显示';
    });
  }

  Future<void> _toggleDarkMode(bool enabled) async {
    final Database? db = _db;
    if (db == null) {
      return;
    }
    await PrefDao.setDarkMode(db, enabled: enabled);
    if (!mounted) {
      return;
    }
    setState(() {
      _darkMode = enabled;
      _message = enabled ? '已开启深色模式' : '已关闭深色模式';
    });
  }

  void _exit() {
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
      key: const Key('settings_page'),
      body: _loading
          ? Center(
              child: Text(
                '加载中…',
                key: const Key('settings_loading'),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            )
          : _loadError != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      _loadError!,
                      key: const Key('settings_error'),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ),
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 640),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          _buildHeader(context),
                          if (_message != null) ...<Widget>[
                            const SizedBox(height: 8),
                            Text(
                              _message!,
                              key: const Key('settings_message'),
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          _buildBookSection(context),
                          const SizedBox(height: 12),
                          _buildGoalSection(context),
                          const SizedBox(height: 12),
                          _buildProfileSection(context),
                          const SizedBox(height: 12),
                          _buildPreferenceSection(context),
                          const SizedBox(height: 12),
                          StatsPanel(
                            database: _db,
                            clock: widget.clock,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Row(
      children: <Widget>[
        MacosButton(
          key: const Key('settings_back_button'),
          label: '返回',
          icon: Icons.arrow_back,
          style: MacosButtonStyle.ghost,
          onPressed: _exit,
        ),
        const SizedBox(width: 8),
        Text(
          '设置',
          key: const Key('settings_title'),
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: theme.textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildBookSection(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return MacosCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _buildSectionTitle(context, '词书选择'),
          Text(
            '当前词书：$_bookName',
            key: const Key('settings_current_book_text'),
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: <Widget>[
              for (final String bookId in widget.availableBookIds)
                MacosButton(
                  key: ValueKey<String>('settings_book_$bookId'),
                  label: _bookLabel(bookId),
                  icon: _currentBook == bookId
                      ? Icons.check_circle
                      : Icons.book_outlined,
                  style: _currentBook == bookId
                      ? MacosButtonStyle.primary
                      : MacosButtonStyle.secondary,
                  onPressed: () => _selectBook(bookId),
                ),
            ],
          ),
          if (_bookError != null) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              _bookError!,
              key: const Key('settings_book_error'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildGoalSection(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return MacosCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _buildSectionTitle(context, '每日学习目标'),
          Text(
            '范围 ${AppConstants.minDailyGoal}~${AppConstants.maxDailyGoal}，当前 $_dailyGoal',
            key: const Key('settings_daily_goal_current'),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          MacosTextField(
            key: const Key('settings_daily_goal_field'),
            controller: _goalController,
            label: '每日学习目标',
            hint: '${AppConstants.minDailyGoal}~${AppConstants.maxDailyGoal}',
            prefixIcon: Icons.flag_outlined,
            keyboardType: TextInputType.number,
            errorText: _goalError,
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: MacosButton(
              key: const Key('settings_daily_goal_save_button'),
              label: _savingGoal ? '保存中…' : '保存目标',
              onPressed: _savingGoal ? null : _saveDailyGoal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileSection(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return MacosCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _buildSectionTitle(context, '昵称与头像'),
          Text(
            '当前昵称：${_nickname.isEmpty ? '未设置' : _nickname}',
            key: const Key('settings_current_nickname_text'),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          MacosTextField(
            key: const Key('settings_nickname_field'),
            controller: _nicknameController,
            label: '昵称',
            hint: '1~${AppConstants.maxNicknameLength} 个字符',
            prefixIcon: Icons.person_outline,
            errorText: _nicknameError,
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: MacosButton(
              key: const Key('settings_nickname_save_button'),
              label: '保存昵称',
              style: MacosButtonStyle.secondary,
              onPressed: _saveNickname,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            '选择头像',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              for (final String id in AppConstants.avatarIds)
                _AvatarOption(
                  key: ValueKey<String>('settings_avatar_$id'),
                  id: id,
                  selected: _avatarId == id,
                  onTap: () => _selectAvatar(id),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPreferenceSection(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return MacosCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _buildSectionTitle(context, '偏好设置'),
          Material(
            type: MaterialType.transparency,
            child: SwitchListTile(
              key: const Key('settings_show_phonetic_switch'),
              contentPadding: EdgeInsets.zero,
              title: const Text('显示音标'),
              subtitle: Text(
                '单词卡片与学习/复习页展示音标',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              value: _showPhonetic,
              onChanged: _toggleShowPhonetic,
            ),
          ),
          Material(
            type: MaterialType.transparency,
            child: SwitchListTile(
              key: const Key('settings_dark_mode_switch'),
              contentPadding: EdgeInsets.zero,
              title: const Text('深色模式'),
              subtitle: Text(
                '保存深色外观偏好',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              value: _darkMode,
              onChanged: _toggleDarkMode,
            ),
          ),
        ],
      ),
    );
  }
}

class _AvatarOption extends StatelessWidget {
  const _AvatarOption({
    super.key,
    required this.id,
    required this.selected,
    required this.onTap,
  });

  final String id;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color primary = Theme.of(context).colorScheme.primary;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 56,
        height: 56,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? primary : Colors.transparent,
            width: 2.5,
          ),
        ),
        child: ClipOval(
          child: Image.asset(
            'assets/images/avatar_$id.png',
            fit: BoxFit.cover,
          ),
        ),
      ),
    );
  }
}
