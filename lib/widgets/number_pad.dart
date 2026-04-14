import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';

/// 自定义数字键盘组件
///
/// 提供 0-9、小数点和退格键，带按压缩放动画和触觉反馈。
/// 长按退格键可触发清空操作。
class NumberPad extends StatelessWidget {
  /// 数字键按下回调，参数为按下的字符
  final ValueChanged<String> onKeyPressed;

  /// 退格键按下回调
  final VoidCallback onBackspace;

  /// 长按退格键时的清空回调（可选）
  final VoidCallback? onClear;

  const NumberPad({
    super.key,
    required this.onKeyPressed,
    required this.onBackspace,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(20),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildRow(['1', '2', '3'], isDark),
            const SizedBox(height: 10),
            _buildRow(['4', '5', '6'], isDark),
            const SizedBox(height: 10),
            _buildRow(['7', '8', '9'], isDark),
            const SizedBox(height: 10),
            _buildRow(['.', '0', 'back'], isDark),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  /// 构建键盘的一行按键
  ///
  /// @param keys 该行的按键字符列表（'back' 表示退格键）
  /// @param isDark 是否为深色模式
  /// @returns 包含该行所有按键的 Row
  Widget _buildRow(List<String> keys, bool isDark) {
    return Row(
      children: keys.map((key) {
        if (key == 'back') {
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: _KeyButton(
                icon: Icons.backspace_outlined,
                onTap: onBackspace,
                onLongPress: onClear,
                isDark: isDark,
                isIcon: true,
              ),
            ),
          );
        }
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: _KeyButton(
              text: key,
              onTap: () => onKeyPressed(key),
              isDark: isDark,
            ),
          ),
        );
      }).toList(),
    );
  }
}

/// 数字键盘按键组件
///
/// 支持按压缩放动画和长按退格清空功能。
class _KeyButton extends StatefulWidget {
  final String? text;
  final IconData? icon;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool isDark;
  final bool isIcon;

  const _KeyButton({
    this.text,
    this.icon,
    required this.onTap,
    this.onLongPress,
    required this.isDark,
    this.isIcon = false,
  });

  @override
  State<_KeyButton> createState() => _KeyButtonState();
}

class _KeyButtonState extends State<_KeyButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 100),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.92).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails details) {
    _controller.forward();
    HapticFeedback.lightImpact();
  }

  void _onTapUp(TapUpDetails details) {
    _controller.reverse();
  }

  void _onTapCancel() {
    _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = widget.isDark ? AppColors.darkBackground : AppColors.background;
    final textColor = widget.isDark ? AppColors.darkTextPrimary : AppColors.textPrimary;

    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (context, child) {
          return Transform.scale(
            scale: _scaleAnimation.value,
            child: Container(
              height: 64,
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withAlpha(13),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: widget.isIcon
                  ? Icon(widget.icon, size: 26, color: textColor)
                  : Text(
                      widget.text ?? '',
                      style: TextStyle(
                        fontSize: 30,
                        fontWeight: FontWeight.w500,
                        color: textColor,
                      ),
                    ),
            ),
          );
        },
      ),
    );
  }
}
