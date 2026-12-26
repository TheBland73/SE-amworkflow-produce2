import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'core/constants.dart';
import 'pages/login_page.dart';
import 'services/app_bootstrap.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final AppBootstrap bootstrap = AppBootstrap();
  runApp(BeiBeiApp(bootstrap: bootstrap));
}

/// 应用根 Widget：macOS 风格主题，首路由为登录页。
///
/// 传入 [bootstrap] 时，启动即执行数据层初始化门控
/// （打开数据库 → 清理悬挂会话 → 首次导入词书 → READY）；
/// 登录页提交前会等待门控就绪，失败时展示重试入口。
class BeiBeiApp extends StatefulWidget {
  const BeiBeiApp({super.key, this.bootstrap});

  final AppBootstrap? bootstrap;

  @override
  State<BeiBeiApp> createState() => _BeiBeiAppState();
}

class _BeiBeiAppState extends State<BeiBeiApp> {
  @override
  void initState() {
    super.initState();
    final AppBootstrap? bootstrap = widget.bootstrap;
    if (bootstrap != null) {
      unawaited(bootstrap.run());
    }
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF4A90E2),
      brightness: Brightness.light,
    );
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: colorScheme,
        scaffoldBackgroundColor: const Color(0xFFF5F5F7),
        cardTheme: CardThemeData(
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFFF5F5F7),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none,
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
          ),
        ),
      ),
      home: LoginPage(bootstrap: widget.bootstrap),
    );
  }
}
