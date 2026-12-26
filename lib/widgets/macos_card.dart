import 'package:material_ui/material_ui.dart';

/// macOS 风格卡片：圆角白底、浅描边与柔和投影，可选点击与水波纹。
class MacosCard extends StatelessWidget {
  const MacosCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.onTap,
    this.color,
    this.borderRadius = 16,
    this.width,
    this.height,
  });

  /// 卡片内容。
  final Widget child;

  /// 内容区内边距。
  final EdgeInsetsGeometry padding;

  /// 点击回调；为空时卡片不可点击。
  final VoidCallback? onTap;

  /// 背景色，默认白色。
  final Color? color;

  /// 圆角半径。
  final double borderRadius;

  /// 固定宽度。
  final double? width;

  /// 固定高度。
  final double? height;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(borderRadius);
    Widget content = Padding(padding: padding, child: child);
    if (onTap != null) {
      content = InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: content,
      );
    }
    return Container(
      width: width,
      height: height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: color ?? Colors.white,
        borderRadius: radius,
        border: Border.all(color: const Color(0xFFE8E8ED)),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: onTap == null
          ? content
          : Material(type: MaterialType.transparency, child: content),
    );
  }
}
