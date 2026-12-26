import 'package:material_ui/material_ui.dart';

import '../core/constants.dart';

/// 登录页：输入本地昵称（1~20 字符）并选择内置头像。
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _nicknameController = TextEditingController();
  String _avatarId = AppConstants.avatarIds.first;
  String? _errorText;

  @override
  void dispose() {
    _nicknameController.dispose();
    super.dispose();
  }

  void _onNicknameChanged(String value) {
    setState(() {
      _errorText = null;
    });
  }

  void _submit() {
    final nickname = _nicknameController.text.trim();
    if (nickname.isEmpty) {
      setState(() {
        _errorText = '昵称不能为空';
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
      _errorText = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('欢迎，$nickname')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final nickname = _nicknameController.text.trim();
    final canSubmit = nickname.isNotEmpty;

    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(28, 20, 28, 28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: const [
                        _WindowDot(color: Color(0xFFFF5F57)),
                        SizedBox(width: 8),
                        _WindowDot(color: Color(0xFFFEBC2E)),
                        SizedBox(width: 8),
                        _WindowDot(color: Color(0xFF28C840)),
                      ],
                    ),
                    const SizedBox(height: 20),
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
                    TextField(
                      controller: _nicknameController,
                      maxLength: AppConstants.maxNicknameLength + 10,
                      onChanged: _onNicknameChanged,
                      onSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        labelText: '昵称',
                        hintText: '请输入你的昵称',
                        prefixIcon: const Icon(Icons.person_outline),
                        errorText: _errorText,
                        counterText: '',
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      '选择头像',
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        for (final id in AppConstants.avatarIds)
                          _AvatarOption(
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
                    FilledButton(
                      onPressed: canSubmit ? _submit : null,
                      child: const Text('进入贝贝单词'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WindowDot extends StatelessWidget {
  const _WindowDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _AvatarOption extends StatelessWidget {
  const _AvatarOption({
    required this.id,
    required this.selected,
    required this.onTap,
  });

  final String id;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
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
