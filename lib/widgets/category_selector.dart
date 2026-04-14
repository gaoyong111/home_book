import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/category.dart';
import '../models/transaction.dart';
import '../theme/app_theme.dart';

/// 分类选择器 - 网格布局 + 圆形选中效果
///
/// 根据交易类型（收入/支出）展示对应的预设分类列表，
/// 选中分类时显示彩色边框和阴影动画效果。
class CategorySelector extends StatelessWidget {
  /// 当前交易类型，决定展示支出还是收入分类
  final TransactionType type;

  /// 当前选中的分类名称
  final String selectedCategory;

  /// 分类选中时的回调，参数为分类名称
  final ValueChanged<String> onCategorySelected;

  const CategorySelector({
    super.key,
    required this.type,
    required this.selectedCategory,
    required this.onCategorySelected,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final categories = type == TransactionType.expense
        ? defaultExpenseCategories
        : defaultIncomeCategories;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 5,
        childAspectRatio: 0.85,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: categories.length,
      itemBuilder: (context, index) {
        final category = categories[index];
        final isSelected = category.name == selectedCategory;

        return GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            onCategorySelected(category.name);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutBack,
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkSurface : AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isSelected ? category.color : Colors.transparent,
                width: 2.5,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: category.color.withAlpha(51),
                        blurRadius: 12,
                        spreadRadius: 2,
                      ),
                    ]
                  : [
                      BoxShadow(
                        color: Colors.black.withAlpha(8),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Emoji 圆形背景
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: category.color.withAlpha(isDark ? 51 : 26),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      category.emoji,
                      style: const TextStyle(fontSize: 24),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  category.name,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                    color: isSelected
                        ? category.color
                        : (isDark ? AppColors.darkTextSecondary : AppColors.textSecondary),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// 分类图标显示组件
///
/// 在圆形背景上展示分类对应的 emoji 图标，
/// 用于交易列表等场景中的分类标识。
class CategoryIcon extends StatelessWidget {
  /// 分类名称
  final String category;

  /// 是否为支出分类
  final bool isExpense;

  /// 图标尺寸（宽高相同）
  final double size;

  /// 是否显示边框
  final bool showBorder;

  const CategoryIcon({
    super.key,
    required this.category,
    required this.isExpense,
    this.size = 40,
    this.showBorder = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final data = _getCategoryData();

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: data.color.withAlpha(isDark ? 51 : 26),
        shape: BoxShape.circle,
        border: showBorder
            ? Border.all(color: data.color.withAlpha(128), width: 1.5)
            : null,
      ),
      child: Center(
        child: Text(
          data.emoji,
          style: TextStyle(fontSize: size * 0.5),
        ),
      ),
    );
  }

  /// 根据分类名称查找对应的分类数据
  ///
  /// @returns 匹配的 Category，未找到时返回默认占位分类
  Category _getCategoryData() {
    final categories = isExpense ? defaultExpenseCategories : defaultIncomeCategories;
    return categories.firstWhere(
      (c) => c.name == category || category.startsWith(c.name),
      orElse: () => Category(
        name: category,
        emoji: '📋',
        color: AppColors.textSecondary,
        isExpense: isExpense,
      ),
    );
  }
}

/// 获取分类对应的显示颜色
///
/// 根据分类名称和收支类型从预设列表中查找颜色，
/// 未找到时返回默认灰色。
///
/// @param category 分类名称
/// @param isExpense 是否为支出分类
/// @returns 分类对应的颜色值
Color getCategoryColor(String category, bool isExpense) {
  final categories = isExpense ? defaultExpenseCategories : defaultIncomeCategories;
  return categories.firstWhere(
    (c) => c.name == category || category.startsWith(c.name),
    orElse: () => Category(
      name: category,
      emoji: '📋',
      color: AppColors.textSecondary,
      isExpense: isExpense,
    ),
  ).color;
}
