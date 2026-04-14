import '../models/transaction.dart';

/// 交易筛选服务
///
/// 提供纯函数式的交易筛选能力，不依赖状态。
/// 所有方法均为静态方法，可独立于 Provider 使用。
class TransactionFilter {

  /// 按条件筛选交易列表
  ///
  /// 支持按类型、分类、日期范围、关键词进行组合筛选，
  /// 结果按日期倒序排列。
  ///
  /// @param transactions 全量交易列表
  /// @param type 交易类型筛选（null 表示不筛选）
  /// @param category 分类筛选（null 表示不筛选）
  /// @param startDate 开始日期（null 表示不限制）
  /// @param endDate 结束日期（null 表示不限制）
  /// @param keyword 搜索关键词（null 表示不搜索）
  /// @returns 筛选后的交易列表，按日期倒序排列
  static List<Transaction> filter({
    required List<Transaction> transactions,
    TransactionType? type,
    String? category,
    DateTime? startDate,
    DateTime? endDate,
    String? keyword,
  }) {
    var result = List<Transaction>.from(transactions);

    // 按类型筛选
    if (type != null) {
      result = result.where((t) => t.type == type).toList();
    }

    // 按分类筛选
    if (category != null) {
      result = result.where((t) => t.category == category).toList();
    }

    // 按日期范围筛选
    if (startDate != null) {
      result = result.where((t) =>
        t.date.isAfter(startDate.subtract(const Duration(days: 1)))
      ).toList();
    }
    if (endDate != null) {
      result = result.where((t) =>
        t.date.isBefore(endDate.add(const Duration(days: 1)))
      ).toList();
    }

    // 按关键词搜索（匹配标题、分类、金额）
    if (keyword != null && keyword.isNotEmpty) {
      final query = keyword.toLowerCase();
      result = result.where((t) {
        return t.title.toLowerCase().contains(query) ||
            t.category.toLowerCase().contains(query) ||
            t.amountDisplay.contains(query);
      }).toList();
    }

    // 按日期倒序排列
    result.sort((a, b) => b.date.compareTo(a.date));
    return result;
  }

  /// 按周期筛选交易列表
  ///
  /// 根据指定的周期类型（今日/本周/本月/全部）筛选交易。
  /// 日期判断基于交易日期的年月日部分。
  ///
  /// @param transactions 全量交易列表
  /// @param period 周期类型：'today' | 'week' | 'month' | 'all'
  /// @returns 筛选后的交易列表，按日期倒序排列
  static List<Transaction> filterByPeriod({
    required List<Transaction> transactions,
    required String period,
  }) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    List<Transaction> filtered;

    switch (period) {
      case 'today':
        filtered = transactions.where((t) {
          final date = DateTime(t.date.year, t.date.month, t.date.day);
          return date.isAtSameMomentAs(today);
        }).toList();
        break;

      case 'week':
        final weekStart = today.subtract(Duration(days: today.weekday - 1));
        filtered = transactions.where((t) {
          return t.date.isAfter(weekStart.subtract(const Duration(days: 1)));
        }).toList();
        break;

      case 'month':
        filtered = transactions.where((t) {
          return t.date.month == now.month && t.date.year == now.year;
        }).toList();
        break;

      case 'all':
      default:
        filtered = List<Transaction>.from(transactions);
    }

    // 按日期倒序排列
    filtered.sort((a, b) => b.date.compareTo(a.date));
    return filtered;
  }
}
