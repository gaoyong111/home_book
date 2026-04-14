import '../models/transaction.dart';

/// 交易统计服务
///
/// 提供纯函数式的交易统计能力，不依赖状态。
/// 所有金额单位为"分"（int 类型）。
class TransactionStats {

  /// 按分类汇总金额
  ///
  /// @param transactions 交易列表
  /// @param type 交易类型筛选（null 表示统计全部类型）
  /// @returns 分类名称 -> 金额（分）的映射
  static Map<String, int> getCategoryStats(
    List<Transaction> transactions, {
    TransactionType? type,
  }) {
    var filtered = transactions;
    if (type != null) {
      filtered = filtered.where((t) => t.type == type).toList();
    }
    final stats = <String, int>{};
    for (var t in filtered) {
      stats[t.category] = (stats[t.category] ?? 0) + t.amount;
    }
    return stats;
  }

  /// 按月汇总收入支出
  ///
  /// @param transactions 交易列表
  /// @param type 交易类型筛选（null 表示统计全部类型）
  /// @returns 月份字符串（'YYYY-MM'） -> 金额（分）的映射
  static Map<String, int> getMonthlyStats(
    List<Transaction> transactions, {
    TransactionType? type,
  }) {
    var filtered = transactions;
    if (type != null) {
      filtered = filtered.where((t) => t.type == type).toList();
    }
    final stats = <String, int>{};
    for (var t in filtered) {
      final key = '${t.date.year}-${t.date.month.toString().padLeft(2, '0')}';
      stats[key] = (stats[key] ?? 0) + t.amount;
    }
    return stats;
  }

  /// 计算总收入
  ///
  /// @param transactions 交易列表
  /// @returns 总收入金额（分）
  static int totalIncome(List<Transaction> transactions) {
    return transactions
        .where((t) => t.type == TransactionType.income)
        .fold(0, (sum, t) => sum + t.amount);
  }

  /// 计算总支出
  ///
  /// @param transactions 交易列表
  /// @returns 总支出金额（分）
  static int totalExpense(List<Transaction> transactions) {
    return transactions
        .where((t) => t.type == TransactionType.expense)
        .fold(0, (sum, t) => sum + t.amount);
  }

  /// 计算余额（收入 - 支出）
  ///
  /// @param transactions 交易列表
  /// @returns 余额（分），正数为盈余，负数为亏损
  static int balance(List<Transaction> transactions) {
    return totalIncome(transactions) - totalExpense(transactions);
  }
}
