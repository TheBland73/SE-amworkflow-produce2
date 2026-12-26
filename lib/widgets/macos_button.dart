import 'package:material_ui/material_ui.dart';

/// 按钮视觉风格：主操作、次操作与无边框操作。
enum MacosButtonStyle { primary, secondary, ghost }

/// macOS 风格按钮：圆角、统一内边距，支持可选图标与整宽展开。
class MacosButton extends StatelessWidget {
  const MacosButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.style = MacosButtonStyle.primary,
    this.expand = false,
  });

  /// 按钮文字。
  final String label;

  /// 点击回调；为空时按钮禁用。
  final VoidCallback? onPressed;

  /// 可选的前置图标。
  final IconData? icon;

  /// 视觉风格。
  final MacosButtonStyle style;

  /// 是否撑满父级宽度。
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(10);
    final Widget content = icon == null
        ? Text(label)
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(icon, size: 18),
              const SizedBox(width: 6),
              Text(label),
            ],
          );

    final Widget button;
    switch (style) {
      case MacosButtonStyle.primary:
        button = FilledButton(
          onPressed: onPressed,
          style: FilledButton.styleFrom(
            shape: RoundedRectangleBorder(borderRadius: radius),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          ),
          child: content,
        );
      case MacosButtonStyle.secondary:
        button = OutlinedButton(
          onPressed: onPressed,
          style: OutlinedButton.styleFrom(
            shape: RoundedRectangleBorder(borderRadius: radius),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            side: const BorderSide(color: Color(0xFFD5D5DC)),
            backgroundColor: Colors.white,
          ),
          child: content,
        );
      case MacosButtonStyle.ghost:
        button = TextButton(
          onPressed: onPressed,
          style: TextButton.styleFrom(
            shape: RoundedRectangleBorder(borderRadius: radius),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
          child: content,
        );
    }

    if (expand) {
      return SizedBox(width: double.infinity, child: button);
    }
    return button;
  }
}
