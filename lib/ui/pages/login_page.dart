import 'package:material_ui/material_ui.dart';

import '../../state/app_state.dart';
import '../theme/mac_theme.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key, required this.state});
  final AppState state;

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _nickname = TextEditingController();
  final _password = TextEditingController();
  String? _error;
  bool _busy = false;
  bool _hidePassword = true;

  @override
  void dispose() {
    _nickname.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await widget.state.login(_nickname.text, _password.text);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFEAF4FF), MacColors.bg, Color(0xFFF1EEFF)],
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                children: [
                  Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [MacColors.blue, MacColors.indigo],
                      ),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: MacColors.blue.withValues(alpha: 0.28),
                          blurRadius: 30,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      '贝',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 42,
                          fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text('贝贝单词', style: theme.textTheme.headlineLarge),
                  const SizedBox(height: 6),
                  const Text(
                    '轻轻一点，把今天的单词留下来。',
                    style: TextStyle(color: MacColors.secondary, fontSize: 16),
                  ),
                  const SizedBox(height: 34),
                  Container(
                    padding: const EdgeInsets.all(28),
                    decoration: softCard(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('登录你的学习空间', style: theme.textTheme.titleLarge),
                        const SizedBox(height: 6),
                        const Text(
                          '首次使用会自动创建本地账号；数据只保存在这台设备。',
                          style: TextStyle(
                              color: MacColors.secondary, fontSize: 13),
                        ),
                        const SizedBox(height: 22),
                        TextField(
                          key: const Key('nicknameField'),
                          controller: _nickname,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: '昵称',
                            prefixIcon: Icon(Icons.person_outline_rounded),
                            hintText: '怎么称呼你？',
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          key: const Key('passwordField'),
                          controller: _password,
                          obscureText: _hidePassword,
                          onSubmitted: (_) => _submit(),
                          decoration: InputDecoration(
                            labelText: '密码（至少 4 位）',
                            prefixIcon: const Icon(Icons.lock_outline_rounded),
                            suffixIcon: IconButton(
                              tooltip: _hidePassword ? '显示密码' : '隐藏密码',
                              onPressed: () => setState(
                                  () => _hidePassword = !_hidePassword),
                              icon: Icon(
                                _hidePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                            ),
                          ),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: MacColors.red.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              _error!,
                              key: const Key('loginError'),
                              style: const TextStyle(
                                  color: MacColors.red,
                                  fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                        const SizedBox(height: 22),
                        FilledButton(
                          key: const Key('loginButton'),
                          onPressed: _busy ? null : _submit,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Text(_busy ? '正在进入…' : '进入贝贝单词'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.lock_rounded,
                          size: 14, color: MacColors.secondary),
                      SizedBox(width: 6),
                      Text(
                        '离线优先 · 密码加盐哈希 · 不上传个人词库',
                        style:
                            TextStyle(color: MacColors.secondary, fontSize: 12),
                      ),
                    ],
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
