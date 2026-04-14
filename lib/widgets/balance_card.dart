import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// 余额卡片 - 展示收入、支出和结余，带数字动画效果
///
/// 所有金额参数单位为"分"（int），内部显示时转换为元。
class BalanceCard extends StatefulWidget {
  /// 收入总额，单位：分
  final int income;

  /// 支出总额，单位：分
  final int expense;

  /// 结余（收入 - 支出），单位：分
  final int balance;

  const BalanceCard({
    super.key,
    required this.income,
    required this.expense,
    required this.balance,
  });

  @override
  State<BalanceCard> createState() => _BalanceCardState();
}

class _BalanceCardState extends State<BalanceCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _balanceAnimation;
  late Animation<double> _incomeAnimation;
  late Animation<double> _expenseAnimation;

  double _prevBalance = 0;
  double _prevIncome = 0;
  double _prevExpense = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _setupAnimations();
    _controller.forward();
  }

  /// 根据当前 widget 值设置动画插值
  void _setupAnimations() {
    _balanceAnimation = Tween<double>(
      begin: _prevBalance,
      end: widget.balance / 100.0,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    ));
    _incomeAnimation = Tween<double>(
      begin: _prevIncome,
      end: widget.income / 100.0,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    ));
    _expenseAnimation = Tween<double>(
      begin: _prevExpense,
      end: widget.expense / 100.0,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    ));
  }

  @override
  void didUpdateWidget(BalanceCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.balance != widget.balance ||
        oldWidget.income != widget.income ||
        oldWidget.expense != widget.expense) {
      _prevBalance = oldWidget.balance / 100.0;
      _prevIncome = oldWidget.income / 100.0;
      _prevExpense = oldWidget.expense / 100.0;
      _controller.reset();
      _setupAnimations();
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isPositive = widget.balance >= 0;
    final gradientColors = isPositive
        ? [
            AppColors.income.withAlpha(230),
            AppColors.income.withAlpha(179),
          ]
        : [
            AppColors.expense.withAlpha(230),
            AppColors.expense.withAlpha(179),
          ];

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Container(
          margin: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: gradientColors,
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: (isPositive ? AppColors.income : AppColors.expense).withAlpha(51),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(51),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          isPositive ? '💰' : '⚠️',
                          style: const TextStyle(fontSize: 14),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          isPositive ? '结余' : '超支',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // 动画数字
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '¥',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _balanceAnimation.value.abs().toStringAsFixed(2),
                    style: const TextStyle(
                      fontSize: 42,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: -1.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              // 收支统计
              Container(
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(26),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildStatItem(
                        '收入',
                        _incomeAnimation.value,
                        Icons.arrow_upward,
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 40,
                      color: Colors.white24,
                    ),
                    Expanded(
                      child: _buildStatItem(
                        '支出',
                        _expenseAnimation.value,
                        Icons.arrow_downward,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// 构建单个统计项（收入或支出）
  ///
  /// @param label 标签文字
  /// @param value 金额（元）
  /// @param icon 图标
  Widget _buildStatItem(String label, double value, IconData icon) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: Colors.white70),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                color: Colors.white70,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          '¥${value.toStringAsFixed(0)}',
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ],
    );
  }
}
