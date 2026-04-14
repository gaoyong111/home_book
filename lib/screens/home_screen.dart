import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/transaction_provider.dart';
import '../services/transaction_filter.dart';
import '../services/transaction_stats.dart';
import '../theme/app_theme.dart';
import '../widgets/transaction_list.dart';
import '../widgets/balance_card.dart';
import '../widgets/empty_state.dart';
import '../widgets/period_tabs.dart';
import 'add_transaction_screen.dart';

/// 首页 - 展示交易列表、余额卡片和周期筛选
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedPeriod = 2; // 0=今天, 1=本周, 2=本月
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;
  Key _listKey = UniqueKey();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// 切换时间周期
  ///
  /// @param period 周期索引（0=今天, 1=本周, 2=本月）
  void _onPeriodChanged(int period) {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedPeriod = period;
      _listKey = UniqueKey(); // 切换时刷新列表
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context, isDark),
            PeriodTabs(
              selectedPeriod: _selectedPeriod,
              onPeriodChanged: _onPeriodChanged,
            ),
            Expanded(
              child: _buildBody(context),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddTransaction(context),
        child: const Icon(Icons.add, size: 28),
      ),
    );
  }

  /// 构建顶部标题栏和搜索框
  Widget _buildHeader(BuildContext context, bool isDark) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 12, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Logo 容器
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.primary,
                      AppColors.primaryLight,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withAlpha(51),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Center(
                  child: Text(
                    '🦐',
                    style: TextStyle(fontSize: 24),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '记账本',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    DateFormat('yyyy年MM月dd日 E').format(DateTime.now()),
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? AppColors.darkTextSecondary : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              IconButton(
                icon: Icon(
                  _isSearching ? Icons.close : Icons.search,
                  color: isDark ? AppColors.darkTextPrimary : AppColors.textPrimary,
                ),
                onPressed: () {
                  setState(() {
                    _isSearching = !_isSearching;
                    if (!_isSearching) {
                      _searchController.clear();
                    }
                  });
                },
              ),
            ],
          ),
          if (_isSearching) ...[
            const SizedBox(height: 12),
            TextField(
              controller: _searchController,
              autofocus: true,
              decoration: InputDecoration(
                hintText: '搜索备注、金额...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                      )
                    : null,
              ),
              onChanged: (_) => setState(() {}),
            ),
          ],
        ],
      ),
    );
  }

  /// 构建页面主体内容（余额卡片 + 交易列表）
  Widget _buildBody(BuildContext context) {
    return Consumer<TransactionProvider>(
      builder: (context, provider, child) {
        final allTransactions = provider.transactions;
        final periodKey = ['today', 'week', 'month'][_selectedPeriod];
        final periodTransactions = TransactionFilter.filterByPeriod(
          transactions: allTransactions,
          period: periodKey,
        );

        // 搜索过滤
        final transactions = TransactionFilter.filter(
          transactions: periodTransactions,
          keyword: _searchController.text.isNotEmpty
              ? _searchController.text
              : null,
        );

        // 计算选定周期的收支
        final periodIncome = TransactionStats.totalIncome(transactions);
        final periodExpense = TransactionStats.totalExpense(transactions);
        final periodBalance = TransactionStats.balance(transactions);

        return Column(
          children: [
            BalanceCard(
              income: periodIncome,
              expense: periodExpense,
              balance: periodBalance,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Row(
                children: [
                  Text(
                    _getPeriodTitle(),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppColors.darkTextPrimary
                          : AppColors.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withAlpha(26),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${transactions.length} 笔',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: transactions.isEmpty
                    ? _buildEmptyState()
                    : TransactionList(
                        key: _listKey,
                        transactions: transactions,
                        onAddTransaction: () => _showAddTransaction(context),
                      ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// 获取当前周期对应的标题文字
  String _getPeriodTitle() {
    final now = DateTime.now();
    switch (_selectedPeriod) {
      case 0:
        return DateFormat('MM月dd日 E').format(now);
      case 1:
        return '本周';
      default:
        return DateFormat('yyyy年MM月').format(now);
    }
  }

  /// 构建空状态占位
  Widget _buildEmptyState() {
    if (_searchController.text.isNotEmpty) {
      return EmptyState.search();
    }
    return EmptyState.list(onAdd: () => _showAddTransaction(context));
  }

  /// 跳转到新增交易页面
  void _showAddTransaction(BuildContext context) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const AddTransactionScreen(),
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.1),
                end: Offset.zero,
              ).animate(CurvedAnimation(
                parent: animation,
                curve: Curves.easeOut,
              )),
              child: child,
            ),
          );
        },
        fullscreenDialog: true,
      ),
    );
  }
}
