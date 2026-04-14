import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/theme_provider.dart';
import '../providers/transaction_provider.dart';
import '../services/export_service.dart';
import '../services/sync_service.dart';
import '../theme/app_theme.dart';

/// 设置页面
///
/// 包含外观设置、数据导出/备份、应用信息等功能。
/// 同步数据选项旁显示待同步数量 Badge，队列非空时可清除。
class SettingsScreen extends StatelessWidget {
    const SettingsScreen({super.key});

    @override
    Widget build(BuildContext context) {
        return Scaffold(
            appBar: AppBar(
                title: const Text('我的'),
            ),
            body: Consumer2<ThemeProvider, TransactionProvider>(
                builder: (context, themeProvider, txProvider, child) {
                    final pendingCount = txProvider.pendingSyncCount;

                    return ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                            // 外观设置卡片
                            _buildSectionTitle('外观'),
                            const SizedBox(height: 8),
                            _buildSettingCard(
                                context: context,
                                children: [
                                    _ThemeModeSelector(
                                        currentMode: themeProvider.themeMode,
                                        onChanged: (mode) =>
                                            themeProvider.setThemeMode(mode),
                                    ),
                                ],
                            ),

                            const SizedBox(height: 24),

                            // 数据导出卡片
                            _buildSectionTitle('数据'),
                            const SizedBox(height: 8),
                            _buildSettingCard(
                                context: context,
                                children: [
                                    ListTile(
                                        leading: const Icon(Icons.sync_outlined),
                                        title: const Text('同步数据'),
                                        subtitle: Text(
                                            txProvider.isSyncing
                                                ? '正在同步...'
                                                : pendingCount > 0
                                                    ? '$pendingCount 条待同步'
                                                    : '将数据同步到其他设备',
                                            style: const TextStyle(fontSize: 12),
                                        ),
                                        contentPadding: EdgeInsets.zero,
                                        trailing: _buildSyncTrailing(
                                            txProvider: txProvider,
                                            pendingCount: pendingCount,
                                        ),
                                        onTap: txProvider.isSyncing
                                            ? null
                                            : () => _syncData(context, txProvider),
                                    ),
                                    const Divider(),
                                    ListTile(
                                        leading: const Icon(Icons.download_outlined),
                                        title: const Text('导出 JSON'),
                                        subtitle: const Text(
                                            '完整数据备份，金额以分为单位',
                                            style: TextStyle(fontSize: 12),
                                        ),
                                        contentPadding: EdgeInsets.zero,
                                        trailing: const Icon(Icons.chevron_right),
                                        onTap: () => _exportJson(context, txProvider),
                                    ),
                                    const Divider(),
                                    ListTile(
                                        leading: const Icon(Icons.table_chart_outlined),
                                        title: const Text('导出 CSV'),
                                        subtitle: const Text(
                                            '可用 Excel 打开，金额以元为单位',
                                            style: TextStyle(fontSize: 12),
                                        ),
                                        contentPadding: EdgeInsets.zero,
                                        trailing: const Icon(Icons.chevron_right),
                                        onTap: () => _exportCsv(context, txProvider),
                                    ),
                                    // 仅当队列非空时显示"清除待同步队列"选项
                                    if (pendingCount > 0) ...[
                                        const Divider(),
                                        ListTile(
                                            leading: const Icon(
                                                Icons.cloud_off_outlined,
                                                color: Colors.orange,
                                            ),
                                            title: const Text(
                                                '清除待同步队列',
                                                style: TextStyle(color: Colors.orange),
                                            ),
                                            subtitle: Text(
                                                '丢弃 $pendingCount 条未同步的操作',
                                                style: const TextStyle(
                                                    fontSize: 12,
                                                    color: Colors.orange,
                                                ),
                                            ),
                                            contentPadding: EdgeInsets.zero,
                                            trailing: const Icon(Icons.chevron_right),
                                            onTap: () => _confirmClearSyncQueue(
                                                context, txProvider,
                                            ),
                                        ),
                                    ],
                                    const Divider(),
                                    ListTile(
                                        leading: const Icon(
                                            Icons.delete_forever_outlined,
                                            color: Colors.red,
                                        ),
                                        title: const Text(
                                            '清除所有数据',
                                            style: TextStyle(color: Colors.red),
                                        ),
                                        contentPadding: EdgeInsets.zero,
                                        onTap: () => _confirmClearAll(context, txProvider),
                                    ),
                                ],
                            ),

                            const SizedBox(height: 24),

                            // 关于卡片
                            _buildSectionTitle('关于'),
                            const SizedBox(height: 8),
                            _buildSettingCard(
                                context: context,
                                children: [
                                    ListTile(
                                        leading: const Icon(Icons.info_outline),
                                        title: const Text('版本'),
                                        trailing: const Text(
                                            '1.0.0',
                                            style: TextStyle(
                                                color: AppColors.textSecondary,
                                            ),
                                        ),
                                        contentPadding: EdgeInsets.zero,
                                    ),
                                    const Divider(),
                                    ListTile(
                                        leading: const Icon(Icons.code),
                                        title: const Text('HomeBook'),
                                        subtitle: const Text(
                                            '简洁记账，清晰理财',
                                            style: TextStyle(fontSize: 12),
                                        ),
                                        contentPadding: EdgeInsets.zero,
                                    ),
                                ],
                            ),
                        ],
                    );
                },
            ),
        );
    }

    /// 构建同步选项的 trailing 组件
    ///
    /// 同步中显示加载圈，有待同步时显示红色 Badge + 箭头，否则显示箭头。
    static Widget _buildSyncTrailing({
        required TransactionProvider txProvider,
        required int pendingCount,
    }) {
        if (txProvider.isSyncing) {
            return const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
            );
        }

        if (pendingCount > 0) {
            return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                    // 红色圆点 Badge 显示待同步数量
                    Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                        ),
                        decoration: BoxDecoration(
                            color: Colors.red,
                            borderRadius: BorderRadius.circular(10),
                        ),
                        constraints: const BoxConstraints(
                            minWidth: 20,
                            minHeight: 20,
                        ),
                        child: Text(
                            '$pendingCount',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                        ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.chevron_right),
                ],
            );
        }

        return const Icon(Icons.chevron_right);
    }

    /// 触发数据同步
    ///
    /// 调用 [TransactionProvider.sync] 执行同步，
    /// 根据结果显示 SnackBar 提示。
    static Future<void> _syncData(
        BuildContext context,
        TransactionProvider provider,
    ) async {
        final result = await provider.sync();

        if (!context.mounted) return;

        final message = result.message ?? '同步完成';
        final isSuccess = result.status == SyncStatus.success;

        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text(message),
                backgroundColor: isSuccess ? null : Colors.red,
            ),
        );
    }

    /// 导出 JSON 文件
    ///
    /// 检查是否有数据，无数据时提示用户。
    static Future<void> _exportJson(
        BuildContext context,
        TransactionProvider provider,
    ) async {
        if (provider.transactions.isEmpty) {
            _showSnackBar(context, '暂无数据可导出');
            return;
        }

        final json = ExportService.exportToJson(provider.transactions);
        final now = DateTime.now();
        final fileName = 'home_book_${_formatDate(now)}';
        await ExportService.shareFile(json, fileName, 'json');
    }

    /// 导出 CSV 文件
    ///
    /// 检查是否有数据，无数据时提示用户。
    static Future<void> _exportCsv(
        BuildContext context,
        TransactionProvider provider,
    ) async {
        if (provider.transactions.isEmpty) {
            _showSnackBar(context, '暂无数据可导出');
            return;
        }

        final csv = ExportService.exportToCsv(provider.transactions);
        final now = DateTime.now();
        final fileName = 'home_book_${_formatDate(now)}';
        await ExportService.shareFile(csv, fileName, 'csv');
    }

    /// 弹出确认对话框，确认后清除待同步队列
    static Future<void> _confirmClearSyncQueue(
        BuildContext context,
        TransactionProvider provider,
    ) async {
        final count = provider.pendingSyncCount;
        final confirmed = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
                title: const Text('清除待同步队列'),
                content: Text(
                    '队列中有 $count 条未同步的操作。\n'
                    '清除后这些操作将不会被同步到其他设备。\n\n'
                    '确定要清除吗？',
                ),
                actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('取消'),
                    ),
                    TextButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        style: TextButton.styleFrom(
                            foregroundColor: Colors.orange,
                        ),
                        child: const Text('确认清除'),
                    ),
                ],
            ),
        );

        if (confirmed == true && context.mounted) {
            await provider.clearSyncQueue();
            if (context.mounted) {
                _showSnackBar(context, '待同步队列已清除');
            }
        }
    }

    /// 弹出确认对话框，确认后清除所有数据
    static Future<void> _confirmClearAll(
        BuildContext context,
        TransactionProvider provider,
    ) async {
        final confirmed = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
                title: const Text('确认清除'),
                content: const Text(
                    '此操作将删除所有交易记录，且无法恢复。\n\n确定要继续吗？',
                ),
                actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        child: const Text('取消'),
                    ),
                    TextButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        style: TextButton.styleFrom(
                            foregroundColor: Colors.red,
                        ),
                        child: const Text('确认删除'),
                    ),
                ],
            ),
        );

        if (confirmed == true && context.mounted) {
            await provider.deleteAll();
            if (context.mounted) {
                _showSnackBar(context, '所有数据已清除');
            }
        }
    }

    /// 显示底部提示信息
    ///
    /// @param context 上下文
    /// @param message 提示文字
    static void _showSnackBar(BuildContext context, String message) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(message)),
        );
    }

    /// 格式化日期为文件名安全字符串（yyyyMMdd_HHmmss）
    ///
    /// @param date 日期
    /// @returns 格式化后的字符串
    static String _formatDate(DateTime date) {
        return '${date.year}'
            '${date.month.toString().padLeft(2, '0')}'
            '${date.day.toString().padLeft(2, '0')}_'
            '${date.hour.toString().padLeft(2, '0')}'
            '${date.minute.toString().padLeft(2, '0')}'
            '${date.second.toString().padLeft(2, '0')}';
    }

    /// 构建分区标题
    static Widget _buildSectionTitle(String title) {
        return Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Text(
                title,
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                ),
            ),
        );
    }

    /// 构建设置卡片容器
    static Widget _buildSettingCard({
        required BuildContext context,
        required List<Widget> children,
    }) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Container(
            decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                    color: isDark ? AppColors.darkBorder : AppColors.border,
                ),
            ),
            padding: const EdgeInsets.all(16),
            child: Column(
                children: children,
            ),
        );
    }
}

/// 主题模式选择器
class _ThemeModeSelector extends StatelessWidget {
    final ThemeMode currentMode;
    final ValueChanged<ThemeMode> onChanged;

    const _ThemeModeSelector({
        required this.currentMode,
        required this.onChanged,
    });

    @override
    Widget build(BuildContext context) {
        return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
                const ListTile(
                    leading: Icon(Icons.brightness_6_outlined),
                    title: Text('主题模式'),
                    contentPadding: EdgeInsets.zero,
                ),
                const SizedBox(height: 8),
                Row(
                    children: [
                        _buildModeButton(
                            context: context,
                            mode: ThemeMode.system,
                            icon: Icons.brightness_auto,
                            label: '跟随系统',
                        ),
                        const SizedBox(width: 8),
                        _buildModeButton(
                            context: context,
                            mode: ThemeMode.light,
                            icon: Icons.light_mode,
                            label: '浅色',
                        ),
                        const SizedBox(width: 8),
                        _buildModeButton(
                            context: context,
                            mode: ThemeMode.dark,
                            icon: Icons.dark_mode,
                            label: '深色',
                        ),
                    ],
                ),
            ],
        );
    }

    /// 构建单个模式按钮
    Widget _buildModeButton({
        required BuildContext context,
        required ThemeMode mode,
        required IconData icon,
        required String label,
    }) {
        final isSelected = currentMode == mode;
        final isDark = Theme.of(context).brightness == Brightness.dark;

        return Expanded(
            child: GestureDetector(
                onTap: () => onChanged(mode),
                child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.primary.withAlpha(26)
                            : (isDark
                                ? AppColors.darkBackground
                                : AppColors.background),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: isSelected ? AppColors.primary : Colors.transparent,
                            width: 1.5,
                        ),
                    ),
                    child: Column(
                        children: [
                            Icon(
                                icon,
                                size: 24,
                                color: isSelected
                                    ? AppColors.primary
                                    : AppColors.textSecondary,
                            ),
                            const SizedBox(height: 4),
                            Text(
                                label,
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight:
                                        isSelected ? FontWeight.w600 : FontWeight.normal,
                                    color: isSelected
                                        ? AppColors.primary
                                        : AppColors.textSecondary,
                                ),
                            ),
                        ],
                    ),
                ),
            ),
        );
    }
}
