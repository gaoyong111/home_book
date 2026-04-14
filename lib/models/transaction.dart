/// 交易模型 - 记录一笔收入或支出
///
/// 金额以"分"为单位存储（int 类型），避免浮点精度问题。
/// 显示时通过 [amountYuan] 或 [amountDisplay] 转换为元。
class Transaction {
  final String id;
  final String title;

  /// 金额，单位：分（例如 1234 表示 12.34 元）
  final int amount;

  final DateTime date;
  final TransactionType type;
  final String category;

  Transaction({
    required this.id,
    required this.title,
    required this.amount,
    required this.date,
    required this.type,
    required this.category,
  });

  /// 返回以"元"为单位的金额（double），用于需要数值计算的显示场景
  double get amountYuan => amount / 100.0;

  /// 返回格式化的金额字符串，如 "12.34"
  String get amountDisplay => (amount / 100.0).toStringAsFixed(2);

  /// 将交易序列化为 JSON，金额以 int（分）存储
  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'amount': amount,
    'date': date.toIso8601String(),
    'type': type.name,
    'category': category,
  };

  /// 从 JSON 反序列化交易，兼容旧数据（amount 为 double 的情况）
  ///
  /// 兼容策略：
  /// - 如果 amount 是 int，直接使用（已经是分）
  /// - 如果 amount 是 double，则乘以 100 并四舍五入转为分
  factory Transaction.fromJson(Map<String, dynamic> json) {
    final rawAmount = json['amount'];
    int amountInCents;

    if (rawAmount is int) {
      // 新格式：已经是分
      amountInCents = rawAmount;
    } else if (rawAmount is double) {
      // 旧格式：是元，需要转为分
      amountInCents = (rawAmount * 100).round();
    } else {
      amountInCents = 0;
    }

    return Transaction(
      id: json['id'],
      title: json['title'],
      amount: amountInCents,
      date: DateTime.parse(json['date']),
      type: TransactionType.values.firstWhere((e) => e.name == json['type']),
      category: json['category'],
    );
  }
}

/// 交易类型枚举
enum TransactionType { income, expense }

// 分类数据已迁移至 category.dart（defaultExpenseCategories / defaultIncomeCategories）
