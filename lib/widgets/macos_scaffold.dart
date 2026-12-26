import 'package:material_ui/material_ui.dart';

/// macOS 风格页面骨架：浅色渐变背景与安全区包裹。
class MacosScaffold extends StatelessWidget {
  const MacosScaffold({
    super.key,
    required this.body,
    this.padding = EdgeInsets.zero,
    this.backgroundColor,
  });

  /// 页面主体。
  final Widget body;

  /// 主体内边距。
  final EdgeInsetsGeometry padding;

  /// 背景底色；为空时使用默认浅灰。
  final Color? backgroundColor;

  static const Color defaultBackground = Color(0xFFF5F5F7);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor ?? defaultBackground,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[Color(0xFFF8F9FB), Color(0xFFEAEDF4)],
          ),
        ),
        child: SafeArea(
          child: Padding(padding: padding, child: body),
        ),
      ),
    );
  }
}
