/// TransactionStats 统计服务单元测试
///
/// 测试范围：
/// - totalIncome / totalExpense / balance 正确性
/// - getCategoryStats 按分类正确汇总
/// - getMonthlyStats 按月正确分组

import 'package:flutter_test/flutter_test.dart';
import 'package:home_book/models/transaction.dart';
import 'package:home_book/services/transaction_stats.dart';

/// 创建一个测试用的 Transaction
Transaction _makeTx({
  required String id,
  required String title,
  required int amount,
  required DateTime date,
  required TransactionType type,
  required String category,
}) {
  return Transaction(
    id: id,
    title: title,
    amount: amount,
    date: date,
    type: type,
    category: category,
  );
}

void main() {
  final transactions = [
    // 2024-01 收入
    _makeTx(id: '1', title: '工资', amount: 100000, date: DateTime(2024, 1, 5), type: TransactionType.income, category: '工资'),
    _makeTx(id: '2', title: '奖金', amount: 20000, date: DateTime(2024, 1, 15), type: TransactionType.income, category: '奖金'),
    // 2024-01 支出
    _makeTx(id: '3', title: '午餐', amount: 2500, date: DateTime(2024, 1, 10), type: TransactionType.expense, category: '餐饮'),
    _makeTx(id: '4', title: '打车', amount: 1500, date: DateTime(2024, 1, 10), type: TransactionType.expense, category: '交通'),
    _makeTx(id: '5', title: '晚餐', amount: 3000, date: DateTime(2024, 1, 12), type: TransactionType.expense, category: '餐饮'),
    // 2024-02 收入
    _makeTx(id: '6', title: '工资', amount: 100000, date: DateTime(2024, 2, 5), type: TransactionType.income, category: '工资'),
    // 2024-02 支出
    _makeTx(id: '7', title: '房租', amount: 300000, date: DateTime(2024, 2, 1), type: TransactionType.expense, category: '房租'),
    _makeTx(id: '8', title: '电影', amount: 8000, date: DateTime(2024, 2, 14), type: TransactionType.expense, category: '娱乐'),
  ];

  group('TransactionStats', () {
    group('totalIncome', () {
      test('计算总收入', () {
        final result = TransactionStats.totalIncome(transactions);

        // 100000 + 20000 + 100000 = 220000
        expect(result, 220000);
      });

      test('空列表返回 0', () {
        expect(TransactionStats.totalIncome([]), 0);
      });

      test('纯支出列表返回 0', () {
        final expenses = transactions
            .where((t) => t.type == TransactionType.expense)
            .toList();

        expect(TransactionStats.totalIncome(expenses), 0);
      });
    });

    group('totalExpense', () {
      test('计算总支出', () {
        final result = TransactionStats.totalExpense(transactions);

        // 2500 + 1500 + 3000 + 300000 + 8000 = 315000
        expect(result, 315000);
      });

      test('空列表返回 0', () {
        expect(TransactionStats.totalExpense([]), 0);
      });

      test('纯收入列表返回 0', () {
        final incomes = transactions
            .where((t) => t.type == TransactionType.income)
            .toList();

        expect(TransactionStats.totalExpense(incomes), 0);
      });
    });

    group('balance', () {
      test('余额 = 收入 - 支出', () {
        final result = TransactionStats.balance(transactions);

        // 220000 - 315000 = -95000
        expect(result, -95000);
      });

      test('空列表余额为 0', () {
        expect(TransactionStats.balance([]), 0);
      });

      test('只有收入时余额为正', () {
        final incomes = transactions
            .where((t) => t.type == TransactionType.income)
            .toList();

        expect(TransactionStats.balance(incomes), 220000);
      });
    });

    group('getCategoryStats', () {
      test('不传 type 统计全部分类', () {
        final stats = TransactionStats.getCategoryStats(transactions);

        // 餐饮: 2500 + 3000 = 5500
        expect(stats['餐饮'], 5500);
        // 交通: 1500
        expect(stats['交通'], 1500);
        // 工资: 100000 + 100000 = 200000
        expect(stats['工资'], 200000);
        // 奖金: 20000
        expect(stats['奖金'], 20000);
        // 房租: 300000
        expect(stats['房租'], 300000);
        // 娱乐: 8000
        expect(stats['娱乐'], 8000);
      });

      test('按收入类型筛选', () {
        final stats = TransactionStats.getCategoryStats(
          transactions,
          type: TransactionType.income,
        );

        expect(stats.length, 2); // 工资、奖金
        expect(stats['工资'], 200000);
        expect(stats['奖金'], 20000);
        expect(stats.containsKey('餐饮'), false);
      });

      test('按支出类型筛选', () {
        final stats = TransactionStats.getCategoryStats(
          transactions,
          type: TransactionType.expense,
        );

        expect(stats.length, 4); // 餐饮、交通、房租、娱乐
        expect(stats['餐饮'], 5500);
        expect(stats['房租'], 300000);
        expect(stats.containsKey('工资'), false);
      });

      test('空列表返回空 Map', () {
        final stats = TransactionStats.getCategoryStats([]);

        expect(stats, isEmpty);
      });

      test('同一分类多笔交易正确累加', () {
        final txs = [
          _makeTx(id: 'a', title: 'a', amount: 100, date: DateTime(2024, 1, 1), type: TransactionType.expense, category: '餐饮'),
          _makeTx(id: 'b', title: 'b', amount: 200, date: DateTime(2024, 1, 2), type: TransactionType.expense, category: '餐饮'),
          _makeTx(id: 'c', title: 'c', amount: 300, date: DateTime(2024, 1, 3), type: TransactionType.expense, category: '餐饮'),
        ];

        final stats = TransactionStats.getCategoryStats(txs);

        expect(stats['餐饮'], 600);
      });
    });

    group('getMonthlyStats', () {
      test('按月分组汇总', () {
        final stats = TransactionStats.getMonthlyStats(transactions);

        // 2024-01: 100000 + 20000 + 2500 + 1500 + 3000 = 127000
        expect(stats['2024-01'], 127000);
        // 2024-02: 100000 + 300000 + 8000 = 408000
        expect(stats['2024-02'], 408000);
      });

      test('按收入类型按月分组', () {
        final stats = TransactionStats.getMonthlyStats(
          transactions,
          type: TransactionType.income,
        );

        // 2024-01: 100000 + 20000 = 120000
        expect(stats['2024-01'], 120000);
        // 2024-02: 100000
        expect(stats['2024-02'], 100000);
      });

      test('按支出类型按月分组', () {
        final stats = TransactionStats.getMonthlyStats(
          transactions,
          type: TransactionType.expense,
        );

        // 2024-01: 2500 + 1500 + 3000 = 7000
        expect(stats['2024-01'], 7000);
        // 2024-02: 300000 + 8000 = 308000
        expect(stats['2024-02'], 308000);
      });

      test('月份格式为 YYYY-MM（补零）', () {
        final txs = [
          _makeTx(id: 'a', title: 'a', amount: 100, date: DateTime(2024, 3, 1), type: TransactionType.expense, category: '其他'),
        ];

        final stats = TransactionStats.getMonthlyStats(txs);

        expect(stats.containsKey('2024-03'), true);
      });

      test('空列表返回空 Map', () {
        final stats = TransactionStats.getMonthlyStats([]);

        expect(stats, isEmpty);
      });

      test('同一月份多笔交易正确累加', () {
        final txs = [
          _makeTx(id: 'a', title: 'a', amount: 1000, date: DateTime(2024, 6, 1), type: TransactionType.expense, category: '餐饮'),
          _makeTx(id: 'b', title: 'b', amount: 2000, date: DateTime(2024, 6, 15), type: TransactionType.expense, category: '交通'),
          _makeTx(id: 'c', title: 'c', amount: 3000, date: DateTime(2024, 6, 20), type: TransactionType.expense, category: '购物'),
        ];

        final stats = TransactionStats.getMonthlyStats(txs);

        expect(stats['2024-06'], 6000);
      });
    });
  });
}
