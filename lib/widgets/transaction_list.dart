import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/transaction.dart';
import '../providers/transaction_provider.dart';
import '../screens/add_transaction_screen.dart';
import '../theme/app_theme.dart';
import 'category_selector.dart';
import 'empty_state.dart';

/// 交易列表组件 - 按日期分组展示交易记录
///
/// 接收交易列表，按日期分组（今天/昨天/具体日期）展示。
/// 支持左滑删除、点击编辑、空列表时显示 [EmptyState]。
class TransactionList extends StatelessWidget {
  /// 交易记录列表
  final List<Transaction> transactions;

  /// 添加交易的回调（空列表时显示"记一笔"按钮）
  final VoidCallback? onAddTransaction;

  const TransactionList({
    super.key,
    required this.transactions,
    this.onAddTransaction,
  });

  @override
  Widget build(BuildContext context) {
    if (transactions.isEmpty) {
      return EmptyState.list(onAdd: onAddTransaction);
    }

    // 按日期分组
    final grouped = _groupByDate(transactions);

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 100),
      itemCount: grouped.length,
      itemBuilder: (context, index) {
        final entry = grouped.entries.elementAt(index);
        return _buildDateGroup(context, entry.key, entry.value);
      },
    );
  }

  /// 将交易列表按日期分组
  ///
  /// @param transactions 交易列表
  /// @returns 日期标签 -> 交易列表的映射
  Map<String, List<Transaction>> _groupByDate(List<Transaction> transactions) {
    final Map<String, List<Transaction>> grouped = {};
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    for (final t in transactions) {
      final date = DateTime(t.date.year, t.date.month, t.date.day);
      String key;

      if (date.isAtSameMomentAs(today)) {
        key = '今天';
      } else if (date.isAtSameMomentAs(yesterday)) {
        key = '昨天';
      } else {
        key = DateFormat('M月d日').format(t.date);
      }

      grouped.putIfAbsent(key, () => []).add(t);
    }

    return grouped;
  }

  /// 构建日期分组 UI
  ///
  /// @param context 构建上下文
  /// @param dateLabel 日期标签（如"今天"、"昨天"）
  /// @param transactions 该日期下的交易列表
  Widget _buildDateGroup(
    BuildContext context,
    String dateLabel,
    List<Transaction> transactions,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    // 金额以分计算，显示时转为元
    final totalExpense = transactions
        .where((t) => t.type == TransactionType.expense)
        .fold(0, (sum, t) => sum + t.amount);
    final totalIncome = transactions
        .where((t) => t.type == TransactionType.income)
        .fold(0, (sum, t) => sum + t.amount);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 日期标题
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
          child: Row(
            children: [
              Text(
                dateLabel,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              if (totalIncome > 0)
                Text(
                  '+${(totalIncome / 100.0).toStringAsFixed(0)} ',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.income,
                  ),
                ),
              if (totalExpense > 0)
                Text(
                  '-${(totalExpense / 100.0).toStringAsFixed(0)}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.expense,
                  ),
                ),
            ],
          ),
        ),
        // 日期内交易卡片
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? AppColors.darkBorder : AppColors.border,
            ),
          ),
          child: Column(
            children: transactions.asMap().entries.map((entry) {
              final index = entry.key;
              final t = entry.value;
              return _buildTransactionItem(context, t, index < transactions.length - 1);
            }).toList(),
          ),
        ),
      ],
    );
  }

  /// 构建单条交易记录 UI
  ///
  /// @param context 构建上下文
  /// @param t 交易对象
  /// @param showDivider 是否显示底部分割线
  Widget _buildTransactionItem(
    BuildContext context,
    Transaction t,
    bool showDivider,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isExpense = t.type == TransactionType.expense;
    final color = isExpense ? AppColors.expense : AppColors.income;

    return Dismissible(
      key: ValueKey(t.id),
      direction: DismissDirection.endToStart,
      confirmDismiss: (direction) => _confirmDelete(context, t),
      onDismissed: (direction) {
        // confirmDismiss 返回 true 后才到这里，执行实际删除
        context.read<TransactionProvider>().deleteTransaction(t.id);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('已删除「${t.title}」'),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      },
      background: _buildDeleteBackground(isDark),
      child: Column(
        children: [
          InkWell(
            onTap: () => _navigateToEdit(context, t),
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  // 分类图标
                  CategoryIcon(
                    category: t.category,
                    isExpense: isExpense,
                    size: 44,
                  ),
                  const SizedBox(width: 14),
                  // 标题和备注
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.title,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                            color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (t.category.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            t.category,
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  // 金额（使用 amountDisplay 格式化为元）
                  Text(
                    '${isExpense ? '-' : '+'}¥${t.amountDisplay}',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (showDivider)
            Divider(
              height: 1,
              indent: 74,
              color: isDark ? AppColors.darkBorder : AppColors.border,
            ),
        ],
      ),
    );
  }

  /// 构建左滑删除的红色背景
  ///
  /// @param isDark 是否为深色模式
  Widget _buildDeleteBackground(bool isDark) {
    return Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 24),
      decoration: BoxDecoration(
        color: Colors.red,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Icon(
        Icons.delete_outline,
        color: Colors.white,
        size: 24,
      ),
    );
  }

  /// 弹出删除确认对话框
  ///
  /// @param context 构建上下文
  /// @param t 要删除的交易对象
  /// @returns 用户是否确认删除
  Future<bool?> _confirmDelete(BuildContext context, Transaction t) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('确认删除'),
        content: Text('确定要删除「${t.title}」吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('删除'),
          ),
        ],
      ),
    );
  }

  /// 跳转到编辑页面
  ///
  /// @param context 构建上下文
  /// @param t 要编辑的交易对象
  Future<void> _navigateToEdit(BuildContext context, Transaction t) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddTransactionScreen(editingTransaction: t),
      ),
    );
    // 编辑页面返回 true 表示数据已更新，Provider 已自动通知刷新
    // SnackBar 已在编辑页面内显示，此处不再重复提示
  }
  }
}
