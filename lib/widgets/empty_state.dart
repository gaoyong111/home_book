import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// 空状态占位组件
///
/// 在列表为空、搜索无结果等场景下展示友好的提示信息，
/// 可选配操作按钮引导用户操作。
class EmptyState extends StatelessWidget {
  /// 提示图标 emoji
  final String emoji;

  /// 主标题文字
  final String title;

  /// 副标题说明文字
  final String subtitle;

  /// 操作按钮的点击回调
  final VoidCallback? onAction;

  /// 操作按钮的文字标签
  final String? actionLabel;

  const EmptyState({
    super.key,
    required this.emoji,
    required this.title,
    required this.subtitle,
    this.onAction,
    this.actionLabel,
  });

  /// 创建通用空列表状态
  ///
  /// 展示"还没有记录"提示，可选"记一笔"操作按钮。
  ///
  /// @param onAdd 点击"记一笔"按钮的回调
  /// @returns 预配置的 EmptyState 实例
  factory EmptyState.list({VoidCallback? onAdd}) {
    return EmptyState(
      emoji: '📝',
      title: '还没有记录',
      subtitle: '开始记下第一笔吧',
      onAction: onAdd,
      actionLabel: '记一笔',
    );
  }

  /// 创建空搜索结果状态
  ///
  /// 展示"没有找到相关记录"提示，无操作按钮。
  ///
  /// @returns 预配置的 EmptyState 实例
  factory EmptyState.search() {
    return const EmptyState(
      emoji: '🔍',
      title: '没有找到相关记录',
      subtitle: '换个关键词试试',
    );
  }

  /// 创建空统计数据状态
  ///
  /// 展示"暂无统计数据"提示，无操作按钮。
  ///
  /// @returns 预配置的 EmptyState 实例
  factory EmptyState.stats() {
    return const EmptyState(
      emoji: '📊',
      title: '暂无统计数据',
      subtitle: '记录更多账单，\n统计更精准',
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Emoji 容器 - 柔和背景
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: AppColors.primary.withAlpha(isDark ? 26 : 13),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  emoji,
                  style: const TextStyle(fontSize: 48),
                ),
              ),
            ),
            const SizedBox(height: 24),
            // 标题
            Text(
              title,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            // 副标题
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 14,
                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            // 操作按钮
            if (onAction != null && actionLabel != null) ...[
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.add, size: 20),
                label: Text(actionLabel!),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// 加载中状态组件
///
/// 展示居中的加载指示器，可选配提示文字。
class LoadingState extends StatelessWidget {
  /// 加载提示文字（null 则不显示文字）
  final String? message;

  const LoadingState({super.key, this.message});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 40,
            height: 40,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              valueColor: AlwaysStoppedAnimation<Color>(
                isDark ? AppColors.primaryLight : AppColors.primary,
              ),
            ),
          ),
          if (message != null) ...[
            const SizedBox(height: 16),
            Text(
              message!,
              style: TextStyle(
                fontSize: 14,
                color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
