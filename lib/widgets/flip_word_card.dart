import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// 可翻转单词卡片：点击后在正面与背面之间以 Y 轴翻转动画切换。
class FlipWordCard extends StatefulWidget {
  const FlipWordCard({
    super.key,
    required this.front,
    required this.back,
    this.height = 220,
    this.duration = const Duration(milliseconds: 420),
    this.initiallyFlipped = false,
    this.onFlip,
  });

  /// 正面内容（如单词、音标）。
  final Widget front;

  /// 背面内容（如释义、例句）。
  final Widget back;

  /// 卡片高度。
  final double height;

  /// 翻转动画时长。
  final Duration duration;

  /// 初始是否展示背面。
  final bool initiallyFlipped;

  /// 翻转状态变化回调，参数为翻转后是否位于背面。
  final ValueChanged<bool>? onFlip;

  @override
  State<FlipWordCard> createState() => _FlipWordCardState();
}

class _FlipWordCardState extends State<FlipWordCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
      value: widget.initiallyFlipped ? 1 : 0,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _isFlipped => _controller.value >= 0.5;

  void _toggle() {
    final bool next = !_isFlipped;
    if (next) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
    widget.onFlip?.call(next);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '翻转单词卡片',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _toggle,
        child: SizedBox(
          height: widget.height,
          child: AnimatedBuilder(
            animation: _controller,
            builder: (BuildContext context, Widget? child) {
              final double angle = _controller.value * math.pi;
              final bool showBack = _controller.value >= 0.5;
              return Transform(
                alignment: Alignment.center,
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.001)
                  ..rotateY(angle),
                child: showBack
                    ? Transform(
                        alignment: Alignment.center,
                        transform: Matrix4.identity()..rotateY(math.pi),
                        child: widget.back,
                      )
                    : widget.front,
              );
            },
          ),
        ),
      ),
    );
  }
}
