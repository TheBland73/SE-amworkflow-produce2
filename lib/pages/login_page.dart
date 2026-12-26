import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';

import '../core/app_error.dart';
import '../core/constants.dart';
import '../data/app_database.dart';
import '../data/dao/pref_dao.dart';
import '../widgets/macos_button.dart';
import '../widgets/macos_scaffold.dart';
import '../widgets/macos_text_field.dart';
import '../widgets/macos_window.dart';
import 'home_page.dart';

/// 登录页：输入本地昵称（1~20 字符）并选择 4 个内置头像之一。
///
/// 提交后把昵称与头像写入 `user_pref`，随后进入主界面 [HomePage]。
class LoginPage extends StatefulWidget {
  const LoginPage({super.key, this.database, this.clock});

  /// 可注入的数据库；为空时使用应用本地数据库 [AppDatabase]。
  final Database? database;

  /// 可注入的时钟；为空时使用 [DateTime.now]。
  final DateTime Function()? clock;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _nicknameController = TextEditingController();
  String _avatarId = AppConstants.avatarIds.first;
  String? _errorText;
  bool _edited = false;
  bool _submitting = false;

  @override
  void dispose() {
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

  void _onNicknameChanged(String value) {
    setState(() {
      _edited = true;
      _errorText = null;
    });
  }

  Future<void> _submit() async {
    if (_submitting) {
      return;
    }
    final String nickname = _nicknameController.text.trim();
    if (nickname.isEmpty) {
      setState(() {
        _errorText = ErrorCodes.messageOf(ErrorCodes.emptyNickname);
      });
      return;
    }
    if (nickname.length > AppConstants.maxNicknameLength) {
      setState(() {
        _errorText =
            '昵称长度不能超过 ${AppConstants.maxNicknameLength} 个字符';
      });
      return;
    }

    setState(() {
      _submitting = true;
      _errorText = null;
    });

    try {
      final Database db = await _resolveDatabase();
      final AppResult nicknameResult = await PrefDao.setNickname(db, nickname);
      if (!nicknameResult.success) {
        if (!mounted) {
          return;
        }
        setState(() {
          _submitting = false;
          _errorText =
              nicknameResult.message ?? ErrorCodes.messageOf(nicknameResult.errorCode);
        });
        return;
      }
      final AppResult avatarResult = await PrefDao.setAvatarId(db, _avatarId);
      if (!avatarResult.success) {
        if (!mounted) {
          return;
        }
        setState(() {
          _submitting = false;
          _errorText =
              avatarResult.message ?? ErrorCodes.messageOf(avatarResult.errorCode);
        });
        return;
      }
      if (!mounted) {
        return;
      }
      setState(() {
        _submitting = false;
      });
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (BuildContext context) => HomePage(
            database: widget.database,
            clock: widget.clock,
          ),
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _submitting = false;
        _errorText = '登录失败：$error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final String trimmed = _nicknameController.text.trim();
    final bool canSubmit = trimmed.isNotEmpty && !_submitting;
    final String? errorText = _errorText ??
        (_edited && trimmed.isEmpty
            ? ErrorCodes.messageOf(ErrorCodes.emptyNickname)
            : null);

    return MacosScaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: MacosWindow(
              padding: const EdgeInsets.fromLTRB(28, 24, 28, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    AppConstants.appName,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '每天一个单词，轻松备考',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 24),
                  MacosTextField(
                    controller: _nicknameController,
                    label: '昵称',
                    hint: '请输入你的昵称（1~20 个字符）',
                    prefixIcon: Icons.person_outline,
                    errorText: errorText,
                    onChanged: _onNicknameChanged,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) {
                      if (canSubmit) {
                        _submit();
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '选择头像',
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      for (final String id in AppConstants.avatarIds)
                        _AvatarOption(
                          key: ValueKey<String>('avatar_$id'),
                          id: id,
                          selected: _avatarId == id,
                          onTap: () {
                            setState(() {
                              _avatarId = id;
                            });
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  MacosButton(
                    key: const Key('login_submit_button'),
                    label: _submitting ? '登录中…' : '进入贝贝单词',
                    onPressed: canSubmit ? _submit : null,
                    expand: true,
                  ),
                ],
              ),
            ),
          ),
        ),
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
        width: 64,
        height: 64,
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
