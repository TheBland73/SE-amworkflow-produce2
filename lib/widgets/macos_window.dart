import 'package:material_ui/material_ui.dart';

/// macOS 风格窗口容器：圆角白底、细描边、柔和阴影与红黄绿窗口控制点。
class MacosWindow extends StatelessWidget {
  const MacosWindow({
    super.key,
    required this.child,
    this.title,
    this.padding = const EdgeInsets.all(24),
    this.width,
    this.showTrafficLights = true,
  });

  /// 窗口内容。
  final Widget child;

  /// 标题栏文字，可为空。
  final String? title;

  /// 内容区内边距。
  final EdgeInsetsGeometry padding;

  /// 窗口固定宽度；为空时由父级约束决定。
  final double? width;

  /// 是否展示红黄绿窗口控制点。
  final bool showTrafficLights;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final titleText = title;
    return Container(
      width: width,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE3E3E8)),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x1F000000),
            blurRadius: 28,
            offset: Offset(0, 12),
          ),
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: const BoxDecoration(
              color: Color(0xFFF7F7F9),
              border: Border(
                bottom: BorderSide(color: Color(0xFFE8E8ED)),
              ),
            ),
            child: Row(
              children: <Widget>[
                if (showTrafficLights) const MacosTrafficLights(),
                if (titleText != null && titleText.isNotEmpty) ...<Widget>[
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      titleText,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: const Color(0xFF6E6E73),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Padding(padding: padding, child: child),
        ],
      ),
    );
  }
}

/// 红黄绿三色 macOS 窗口控制点。
class MacosTrafficLights extends StatelessWidget {
  const MacosTrafficLights({super.key});

  static const Color closeColor = Color(0xFFFF5F57);
  static const Color minimizeColor = Color(0xFFFEBC2E);
  static const Color zoomColor = Color(0xFF28C840);

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        _TrafficDot(color: closeColor),
        SizedBox(width: 8),
        _TrafficDot(color: minimizeColor),
        SizedBox(width: 8),
        _TrafficDot(color: zoomColor),
      ],
    );
  }
}

class _TrafficDot extends StatelessWidget {
  const _TrafficDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: const Color(0x1A000000)),
      ),
    );
  }
}
