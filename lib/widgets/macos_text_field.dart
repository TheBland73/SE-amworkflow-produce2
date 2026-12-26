import 'package:material_ui/material_ui.dart';

/// macOS 风格输入框：圆角填充、可选标签、提示、错误文本与前置图标。
class MacosTextField extends StatelessWidget {
  const MacosTextField({
    super.key,
    required this.controller,
    this.label,
    this.hint,
    this.errorText,
    this.helperText,
    this.onChanged,
    this.onSubmitted,
    this.prefixIcon,
    this.enabled = true,
    this.autofocus = false,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.maxLength,
  });

  /// 文本控制器。
  final TextEditingController controller;

  /// 输入框标签。
  final String? label;

  /// 占位提示。
  final String? hint;

  /// 校验错误文本。
  final String? errorText;

  /// 辅助说明文本。
  final String? helperText;

  /// 内容变化回调。
  final ValueChanged<String>? onChanged;

  /// 键盘提交回调。
  final ValueChanged<String>? onSubmitted;

  /// 前置图标。
  final IconData? prefixIcon;

  /// 是否可输入。
  final bool enabled;

  /// 是否自动获取焦点。
  final bool autofocus;

  /// 是否为密码输入。
  final bool obscureText;

  /// 键盘类型。
  final TextInputType? keyboardType;

  /// 键盘动作按钮。
  final TextInputAction? textInputAction;

  /// 最大输入长度；为空时不限制。
  final int? maxLength;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      enabled: enabled,
      autofocus: autofocus,
      obscureText: obscureText,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      maxLength: maxLength,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        errorText: errorText,
        helperText: helperText,
        prefixIcon: prefixIcon == null ? null : Icon(prefixIcon),
        counterText: '',
      ),
    );
  }
}
