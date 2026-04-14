import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/transaction.dart';
import '../../providers/transaction_provider.dart';
import '../../services/transaction_stats.dart';
import '../../theme/app_theme.dart';

/// 月度摘要卡片 - 展示当月收支结余及环比变化
class MonthSummaryCard extends StatelessWidget {
  /// 交易数据提供者
  final TransactionProvider provider;

  /// 最近几个月的月份 key 列表
  final List<String> recentMonths;

  const MonthSummaryCard({
    super.key,
    required this.provider,
    required this.recentMonths,
  });

  @override
  Widget build(BuildContext context) {
    if (recentMonths.isEmpty) return const SizedBox();

    final currentMonth = recentMonths.last;
    final lastMonth = recentMonths.length > 1
        ? recentMonths[recentMonths.length - 2]
        : null;

    // 金额以分为单位，转为元用于显示和计算
    final currentIncomeYuan = (TransactionStats.getMonthlyStats(
      provider.transactions,
      type: TransactionType.income,
    )[currentMonth] ?? 0) / 100.0;
    final currentExpenseYuan = (TransactionStats.getMonthlyStats(
      provider.transactions,
      type: TransactionType.expense,
    )[currentMonth] ?? 0) / 100.0;
    final currentBalance = currentIncomeYuan - currentExpenseYuan;

    final lastIncomeYuan = lastMonth != null
        ? (TransactionStats.getMonthlyStats(
            provider.transactions,
            type: TransactionType.income,
          )[lastMonth] ?? 0) / 100.0
        : 0.0;
    final lastExpenseYuan = lastMonth != null
        ? (TransactionStats.getMonthlyStats(
            provider.transactions,
            type: TransactionType.expense,
          )[lastMonth] ?? 0) / 100.0
        : 0.0;
    final lastBalance = lastIncomeYuan - lastExpenseYuan;

    final balanceChange = lastBalance != 0
        ? ((currentBalance - lastBalance) / lastBalance.abs() * 100)
        : 0.0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: currentBalance >= 0
              ? [AppColors.income, AppColors.income.withAlpha(204)]
              : [AppColors.expense, AppColors.expense.withAlpha(204)],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          _buildHeaderRow(currentBalance, balanceChange),
          const SizedBox(height: 16),
          Text(
            '¥${currentBalance.abs().toStringAsFixed(2)}',
            style: const TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          Text(
            currentBalance >= 0 ? '本月结余' : '本月亏损',
            style: const TextStyle(
              fontSize: 14,
              color: Colors.white70,
            ),
          ),
          const SizedBox(height: 20),
          const Divider(color: Colors.white24),
          const SizedBox(height: 12),
          _buildIncomeExpenseRow(currentIncomeYuan, currentExpenseYuan),
        ],
      ),
    );
  }

  /// 构建卡片头部（月份 + 环比变化标签）
  ///
  /// @param currentBalance 当月结余
  /// @param balanceChange 环比变化百分比
  Widget _buildHeaderRow(double currentBalance, double balanceChange) {
    return Row(
      children: [
        Text(
          DateFormat('yyyy年MM月').format(DateTime.now()),
          style: const TextStyle(
            fontSize: 14,
            color: Colors.white70,
          ),
        ),
        const Spacer(),
        if (balanceChange != 0)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withAlpha(51),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  balanceChange > 0
                      ? Icons.arrow_upward
                      : Icons.arrow_downward,
                  size: 14,
                  color: Colors.white,
                ),
                const SizedBox(width: 2),
                Text(
                  '${balanceChange.abs().toStringAsFixed(1)}%',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  /// 构建收支明细行
  ///
  /// @param incomeYuan 收入金额（元）
  /// @param expenseYuan 支出金额（元）
  Widget _buildIncomeExpenseRow(double incomeYuan, double expenseYuan) {
    return Row(
      children: [
        Expanded(
          child: Column(
            children: [
              const Text(
                '收入',
                style: TextStyle(fontSize: 12, color: Colors.white70),
              ),
              const SizedBox(height: 4),
              Text(
                '¥${incomeYuan.toStringAsFixed(0)}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
        Container(width: 1, height: 36, color: Colors.white24),
        Expanded(
          child: Column(
            children: [
              const Text(
                '支出',
                style: TextStyle(fontSize: 12, color: Colors.white70),
              ),
              const SizedBox(height: 4),
              Text(
                '¥${expenseYuan.toStringAsFixed(0)}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
