import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import '../../models/transaction.dart';
import '../../providers/transaction_provider.dart';
import '../../services/transaction_stats.dart';
import '../../theme/app_theme.dart';
import '../../widgets/empty_state.dart';
import 'month_summary_card.dart';

/// 趋势统计 Tab - 折线图展示月度收支趋势
class TrendStatsTab extends StatelessWidget {
  const TrendStatsTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<TransactionProvider>(
      builder: (context, provider, child) {
        final monthlyStats = TransactionStats.getMonthlyStats(
          provider.transactions,
        );
        if (monthlyStats.isEmpty) {
          return EmptyState.stats();
        }

        final sortedKeys = monthlyStats.keys.toList()..sort();
        final incomeStats = TransactionStats.getMonthlyStats(
          provider.transactions,
          type: TransactionType.income,
        );
        final expenseStats = TransactionStats.getMonthlyStats(
          provider.transactions,
          type: TransactionType.expense,
        );

        // 只显示最近6个月
        final recentMonths = sortedKeys.length > 6
            ? sortedKeys.sublist(sortedKeys.length - 6)
            : sortedKeys;

        // 金额以分为单位，转为元计算最大值
        final maxIncome = recentMonths
            .map((m) => (incomeStats[m] ?? 0) / 100.0)
            .fold(0.0, (a, b) => a > b ? a : b);
        final maxExpense = recentMonths
            .map((m) => (expenseStats[m] ?? 0) / 100.0)
            .fold(0.0, (a, b) => a > b ? a : b);
        final maxY = (maxIncome > maxExpense ? maxIncome : maxExpense) * 1.2;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              // 月度对比卡片
              MonthSummaryCard(
                provider: provider,
                recentMonths: recentMonths,
              ),
              const SizedBox(height: 24),

              // 折线图
              _buildLineChart(recentMonths, incomeStats, expenseStats, maxY),
            ],
          ),
        );
      },
    );
  }

  /// 构建折线图容器
  ///
  /// @param recentMonths 最近几个月的月份 key 列表
  /// @param incomeStats 收入统计 Map
  /// @param expenseStats 支出统计 Map
  /// @param maxY Y 轴最大值
  Widget _buildLineChart(
    List<String> recentMonths,
    Map<String, int> incomeStats,
    Map<String, int> expenseStats,
    double maxY,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _buildLegend('收入', AppColors.income),
              const SizedBox(width: 20),
              _buildLegend('支出', AppColors.expense),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 220,
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: maxY / 4,
                  getDrawingHorizontalLine: (value) => FlLine(
                    color: AppColors.border,
                    strokeWidth: 1,
                  ),
                ),
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final index = value.toInt();
                        if (index < 0 || index >= recentMonths.length) {
                          return const SizedBox();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            recentMonths[index].substring(5),
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                minX: 0,
                maxX: (recentMonths.length - 1).toDouble(),
                minY: 0,
                maxY: maxY,
                lineBarsData: [
                  // 收入线（分转元）
                  LineChartBarData(
                    spots: recentMonths.asMap().entries.map((e) {
                      return FlSpot(
                        e.key.toDouble(),
                        (incomeStats[e.value] ?? 0) / 100.0,
                      );
                    }).toList(),
                    isCurved: true,
                    color: AppColors.income,
                    barWidth: 3,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, barData, index) {
                        return FlDotCirclePainter(
                          radius: 4,
                          color: AppColors.income,
                          strokeWidth: 2,
                          strokeColor: Colors.white,
                        );
                      },
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      color: AppColors.income.withAlpha(26),
                    ),
                  ),
                  // 支出线（分转元）
                  LineChartBarData(
                    spots: recentMonths.asMap().entries.map((e) {
                      return FlSpot(
                        e.key.toDouble(),
                        (expenseStats[e.value] ?? 0) / 100.0,
                      );
                    }).toList(),
                    isCurved: true,
                    color: AppColors.expense,
                    barWidth: 3,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, percent, barData, index) {
                        return FlDotCirclePainter(
                          radius: 4,
                          color: AppColors.expense,
                          strokeWidth: 2,
                          strokeColor: Colors.white,
                        );
                      },
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      color: AppColors.expense.withAlpha(26),
                    ),
                  ),
                ],
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipItems: (touchedSpots) {
                      return touchedSpots.map((spot) {
                        final isIncome = spot.barIndex == 0;
                        return LineTooltipItem(
                          '¥${spot.y.toStringAsFixed(0)}',
                          TextStyle(
                            color: isIncome
                                ? AppColors.income
                                : AppColors.expense,
                            fontWeight: FontWeight.bold,
                          ),
                        );
                      }).toList();
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 构建图例标签
  ///
  /// @param label 标签文字
  /// @param color 图例颜色
  Widget _buildLegend(String label, Color color) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
