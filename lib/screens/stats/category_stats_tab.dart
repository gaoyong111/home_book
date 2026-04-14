import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:provider/provider.dart';
import '../../models/transaction.dart';
import '../../models/category.dart';
import '../../providers/transaction_provider.dart';
import '../../services/transaction_stats.dart';
import '../../theme/app_theme.dart';
import '../../widgets/category_selector.dart';
import '../../widgets/empty_state.dart';

/// 分类统计 Tab - 饼图展示各分类占比，列表展示分类明细
class CategoryStatsTab extends StatefulWidget {
  const CategoryStatsTab({super.key});

  @override
  State<CategoryStatsTab> createState() => _CategoryStatsTabState();
}

class _CategoryStatsTabState extends State<CategoryStatsTab> {
  TransactionType? _selectedType = TransactionType.expense;
  int? _touchedPieIndex;

  @override
  Widget build(BuildContext context) {
    return Consumer<TransactionProvider>(
      builder: (context, provider, child) {
        final stats = TransactionStats.getCategoryStats(
          provider.transactions,
          type: _selectedType,
        );
        if (stats.isEmpty) {
          return EmptyState.stats();
        }

        // 金额以分为单位统计，转为元用于显示
        final totalCents = stats.values.fold(0, (a, b) => a + b);
        final totalYuan = totalCents / 100.0;
        final sortedEntries = stats.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              // 类型切换
              Row(
                children: [
                  _buildTypeChip(
                    TransactionType.expense, '支出', AppColors.expense,
                  ),
                  const SizedBox(width: 8),
                  _buildTypeChip(
                    TransactionType.income, '收入', AppColors.income,
                  ),
                  const SizedBox(width: 8),
                  _buildTypeChip(null, '全部', AppColors.primary),
                ],
              ),
              const SizedBox(height: 24),

              // 饼图
              if (sortedEntries.length > 1) ...[
                SizedBox(
                  height: 220,
                  child: PieChart(
                    PieChartData(
                      pieTouchData: PieTouchData(
                        touchCallback: (event, response) {
                          setState(() {
                            if (!event.isInterestedForInteractions ||
                                response == null ||
                                response.touchedSection == null) {
                              _touchedPieIndex = -1;
                              return;
                            }
                            _touchedPieIndex =
                                response.touchedSection!.touchedSectionIndex;
                          });
                        },
                      ),
                      sectionsSpace: 2,
                      centerSpaceRadius: 50,
                      sections: sortedEntries.asMap().entries.map((e) {
                        final index = e.key;
                        final entry = e.value;
                        final amountYuan = entry.value / 100.0;
                        final percent =
                            totalYuan > 0 ? amountYuan / totalYuan : 0;
                        final isTouched = index == _touchedPieIndex;
                        final color = getCategoryColor(
                          entry.key,
                          _selectedType == TransactionType.income,
                        );

                        return PieChartSectionData(
                          value: amountYuan,
                          title: isTouched
                              ? '¥${amountYuan.toStringAsFixed(0)}\n'
                                  '${(percent * 100).toStringAsFixed(1)}%'
                              : '${(percent * 100).toStringAsFixed(0)}%',
                          color: color,
                          radius: isTouched ? 70 : 60,
                          titleStyle: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],

              // 分类列表
              ...sortedEntries.map((entry) {
                final amountYuan = entry.value / 100.0;
                final percent = totalYuan > 0 ? amountYuan / totalYuan : 0;
                final color = getCategoryColor(
                  entry.key,
                  _selectedType == TransactionType.income,
                );

                return _buildCategoryItem(
                  entry.key,
                  amountYuan,
                  percent,
                  color,
                  _selectedType == TransactionType.income,
                );
              }),
            ],
          ),
        );
      },
    );
  }

  /// 构建类型筛选 Chip
  ///
  /// @param type 交易类型，null 表示全部
  /// @param label 显示文字
  /// @param color 主题色
  Widget _buildTypeChip(TransactionType? type, String label, Color color) {
    final isSelected = _selectedType == type;

    return GestureDetector(
      onTap: () => setState(() => _selectedType = type),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? color : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? color : AppColors.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
            color: isSelected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  /// 构建分类统计列表项
  ///
  /// @param category 分类名称
  /// @param amount 金额（元）
  /// @param percent 占比（0~1）
  /// @param color 主题色
  /// @param isIncome 是否为收入分类
  Widget _buildCategoryItem(
    String category,
    double amount,
    double percent,
    Color color,
    bool isIncome,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withAlpha(30),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(
              child: Text(
                _getCategoryEmoji(category),
                style: const TextStyle(fontSize: 24),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  category,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: percent,
                    backgroundColor: AppColors.border,
                    valueColor: AlwaysStoppedAnimation(color),
                    minHeight: 6,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '¥${amount.toStringAsFixed(0)}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${(percent * 100).toStringAsFixed(1)}%',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 获取分类对应的 Emoji
  ///
  /// @param category 分类名称
  /// @returns Emoji 字符串
  String _getCategoryEmoji(String category) {
    final categories = _selectedType == TransactionType.income
        ? defaultIncomeCategories
        : defaultExpenseCategories;
    return categories
        .firstWhere(
          (c) => c.name == category || category.startsWith(c.name),
          orElse: () => Category(
            name: category,
            emoji: '📋',
            color: AppColors.textSecondary,
            isExpense: _selectedType == TransactionType.expense,
          ),
        )
        .emoji;
  }
}
