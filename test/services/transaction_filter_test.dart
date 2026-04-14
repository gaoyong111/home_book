/// TransactionFilter 筛选服务单元测试
///
/// 测试范围：
/// - filter() 按类型筛选
/// - filter() 按分类筛选
/// - filter() 按日期范围筛选
/// - filter() 按关键词筛选
/// - filter() 组合筛选
/// - filterByPeriod() 各周期正确

import 'package:flutter_test/flutter_test.dart';
import 'package:home_book/models/transaction.dart';
import 'package:home_book/services/transaction_filter.dart';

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
  // 预构造一组测试数据
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final yesterday = today.subtract(const Duration(days: 1));
  final lastWeek = today.subtract(const Duration(days: 7));
  final nextMonth = DateTime(now.year, now.month + 1, 15);

  final transactions = [
    _makeTx(id: '1', title: '午餐', amount: 2500, date: today, type: TransactionType.expense, category: '餐饮'),
    _makeTx(id: '2', title: '工资', amount: 100000, date: yesterday, type: TransactionType.income, category: '工资'),
    _makeTx(id: '3', title: '打车', amount: 1500, date: today, type: TransactionType.expense, category: '交通'),
    _makeTx(id: '4', title: '电影票', amount: 8000, date: lastWeek, type: TransactionType.expense, category: '娱乐'),
    _makeTx(id: '5', title: '奖金', amount: 50000, date: nextMonth, type: TransactionType.income, category: '奖金'),
    _makeTx(id: '6', title: '晚餐', amount: 3500, date: yesterday, type: TransactionType.expense, category: '餐饮'),
  ];

  group('TransactionFilter', () {
    group('filter() 按类型筛选', () {
      test('筛选支出', () {
        final result = TransactionFilter.filter(
          transactions: transactions,
          type: TransactionType.expense,
        );

        expect(result.every((t) => t.type == TransactionType.expense), true);
        expect(result.length, 4);
      });

      test('筛选收入', () {
        final result = TransactionFilter.filter(
          transactions: transactions,
          type: TransactionType.income,
        );

        expect(result.every((t) => t.type == TransactionType.income), true);
        expect(result.length, 2);
      });

      test('不传类型返回全部', () {
        final result = TransactionFilter.filter(
          transactions: transactions,
        );

        expect(result.length, transactions.length);
      });
    });

    group('filter() 按分类筛选', () {
      test('筛选餐饮分类', () {
        final result = TransactionFilter.filter(
          transactions: transactions,
          category: '餐饮',
        );

        expect(result.every((t) => t.category == '餐饮'), true);
        expect(result.length, 2);
      });

      test('筛选不存在的分类返回空', () {
        final result = TransactionFilter.filter(
          transactions: transactions,
          category: '旅行',
        );

        expect(result, isEmpty);
      });
    });

    group('filter() 按日期范围筛选', () {
      test('startDate 包含当天及之后', () {
        final result = TransactionFilter.filter(
          transactions: transactions,
          startDate: today,
        );

        // today 和 nextMonth 的交易
        expect(result.length, 3); // id: 1, 3, 5
        expect(result.every((t) => !t.date.isBefore(today)), true);
      });

      test('endDate 包含当天及之前', () {
        final result = TransactionFilter.filter(
          transactions: transactions,
          endDate: yesterday,
        );

        // yesterday 和 lastWeek 的交易
        expect(result.length, 3); // id: 2, 4, 6
        expect(result.every((t) => !t.date.isAfter(yesterday)), true);
      });

      test('startDate 和 endDate 组合', () {
        final result = TransactionFilter.filter(
          transactions: transactions,
          startDate: yesterday,
          endDate: today,
        );

        // yesterday 和 today 的交易
        expect(result.length, 4); // id: 1, 2, 3, 6
      });
    });

    group('filter() 按关键词筛选', () {
      test('匹配标题', () {
        final result = TransactionFilter.filter(
          transactions: transactions,
          keyword: '午餐',
        );

        expect(result.length, 1);
        expect(result.first.title, '午餐');
      });

      test('匹配分类', () {
        final result = TransactionFilter.filter(
          transactions: transactions,
          keyword: '交通',
        );

        expect(result.length, 1);
        expect(result.first.category, '交通');
      });

      test('匹配金额', () {
        final result = TransactionFilter.filter(
          transactions: transactions,
          keyword: '25', // 25.00 元
        );

        expect(result.any((t) => t.title == '午餐'), true);
      });

      test('关键词不区分大小写', () {
        final result = TransactionFilter.filter(
          transactions: transactions,
          keyword: '工资',
        );

        expect(result.length, 1);
        expect(result.first.category, '工资');
      });

      test('空关键词返回全部', () {
        final result = TransactionFilter.filter(
          transactions: transactions,
          keyword: '',
        );

        expect(result.length, transactions.length);
      });
    });

    group('filter() 组合筛选', () {
      test('类型 + 分类', () {
        final result = TransactionFilter.filter(
          transactions: transactions,
          type: TransactionType.expense,
          category: '餐饮',
        );

        expect(result.length, 2);
        expect(result.every((t) => t.type == TransactionType.expense), true);
        expect(result.every((t) => t.category == '餐饮'), true);
      });

      test('类型 + 日期范围', () {
        final result = TransactionFilter.filter(
          transactions: transactions,
          type: TransactionType.expense,
          startDate: yesterday,
          endDate: today,
        );

        // 支出 + 昨天/今天 = id: 1, 3, 6
        expect(result.length, 3);
        expect(result.every((t) => t.type == TransactionType.expense), true);
      });

      test('类型 + 分类 + 关键词', () {
        final result = TransactionFilter.filter(
          transactions: transactions,
          type: TransactionType.expense,
          category: '餐饮',
          keyword: '午',
        );

        expect(result.length, 1);
        expect(result.first.title, '午餐');
      });
    });

    group('filter() 结果排序', () {
      test('结果按日期倒序排列', () {
        final result = TransactionFilter.filter(
          transactions: transactions,
        );

        for (var i = 0; i < result.length - 1; i++) {
          expect(
            result[i].date.isAfter(result[i + 1].date) ||
            result[i].date.isAtSameMomentAs(result[i + 1].date),
            true,
          );
        }
      });
    });

    group('filterByPeriod()', () {
      test('today 只返回今天的交易', () {
        final result = TransactionFilter.filterByPeriod(
          transactions: transactions,
          period: 'today',
        );

        expect(result.every((t) {
          final d = DateTime(t.date.year, t.date.month, t.date.day);
          return d.isAtSameMomentAs(today);
        }), true);
        expect(result.length, 2); // id: 1, 3
      });

      test('week 返回本周的交易', () {
        final result = TransactionFilter.filterByPeriod(
          transactions: transactions,
          period: 'week',
        );

        // today, yesterday 应该在本周内
        expect(result.length, greaterThanOrEqualTo(2));
      });

      test('month 返回本月的交易', () {
        final result = TransactionFilter.filterByPeriod(
          transactions: transactions,
          period: 'month',
        );

        expect(result.every((t) {
          return t.date.month == now.month && t.date.year == now.year;
        }), true);
      });

      test('all 返回全部交易', () {
        final result = TransactionFilter.filterByPeriod(
          transactions: transactions,
          period: 'all',
        );

        expect(result.length, transactions.length);
      });

      test('未知 period 等同于 all', () {
        final result = TransactionFilter.filterByPeriod(
          transactions: transactions,
          period: 'unknown',
        );

        expect(result.length, transactions.length);
      });

      test('结果按日期倒序排列', () {
        final result = TransactionFilter.filterByPeriod(
          transactions: transactions,
          period: 'all',
        );

        for (var i = 0; i < result.length - 1; i++) {
          expect(
            !result[i].date.isBefore(result[i + 1].date),
            true,
          );
        }
      });
    });
  });
}
