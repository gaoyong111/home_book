/// Transaction 模型单元测试
///
/// 测试范围：
/// - toJson / fromJson 正常序列化与反序列化
/// - fromJson 兼容旧的 double amount 格式（12.34 元 -> 1234 分）
/// - fromJson 兼容新的 int amount 格式（1234 分）
/// - amountYuan getter 正确性（1234 -> 12.34）
/// - amountDisplay getter 正确格式化
/// - TransactionType 枚举值正确性

import 'package:flutter_test/flutter_test.dart';
import 'package:home_book/models/transaction.dart';

void main() {
  group('Transaction', () {
    // 构造一个标准测试交易：2024-06-15，午餐，-25.00 元（支出）
    final testTransaction = Transaction(
      id: 't1',
      title: '午餐',
      amount: 2500, // 25.00 元
      date: DateTime(2024, 6, 15, 12, 30),
      type: TransactionType.expense,
      category: '餐饮',
    );

    group('toJson / fromJson 正常序列化', () {
      test('toJson 输出正确字段', () {
        final json = testTransaction.toJson();

        expect(json['id'], 't1');
        expect(json['title'], '午餐');
        expect(json['amount'], 2500);
        expect(json['date'], '2024-06-15T12:30:00.000');
        expect(json['type'], 'expense');
        expect(json['category'], '餐饮');
      });

      test('fromJson 反序列化新格式（int amount）', () {
        final json = testTransaction.toJson();
        final restored = Transaction.fromJson(json);

        expect(restored.id, testTransaction.id);
        expect(restored.title, testTransaction.title);
        expect(restored.amount, testTransaction.amount);
        expect(restored.date, testTransaction.date);
        expect(restored.type, testTransaction.type);
        expect(restored.category, testTransaction.category);
      });

      test('roundtrip 序列化一致性', () {
        final json = testTransaction.toJson();
        final restored = Transaction.fromJson(json);
        final json2 = restored.toJson();

        expect(json2, json);
      });
    });

    group('fromJson 兼容旧 double 格式', () {
      test('旧格式 double 12.34 元转为 1234 分', () {
        final json = <String, dynamic>{
          'id': 'old1',
          'title': '咖啡',
          'amount': 12.34, // 旧格式：元
          'date': '2024-01-10T08:00:00.000',
          'type': 'expense',
          'category': '餐饮',
        };

        final t = Transaction.fromJson(json);

        expect(t.amount, 1234);
        expect(t.amountYuan, closeTo(12.34, 0.001));
      });

      test('旧格式 double 0.01 元转为 1 分', () {
        final json = <String, dynamic>{
          'id': 'old2',
          'title': '小额',
          'amount': 0.01,
          'date': '2024-03-01T00:00:00.000',
          'type': 'expense',
          'category': '其他',
        };

        final t = Transaction.fromJson(json);

        expect(t.amount, 1);
      });

      test('旧格式 double 100.00 元转为 10000 分', () {
        final json = <String, dynamic>{
          'id': 'old3',
          'title': '大额',
          'amount': 100.0,
          'date': '2024-05-20T10:00:00.000',
          'type': 'income',
          'category': '工资',
        };

        final t = Transaction.fromJson(json);

        expect(t.amount, 10000);
        expect(t.type, TransactionType.income);
      });
    });

    group('fromJson 新 int 格式', () {
      test('int 1234 分直接使用', () {
        final json = <String, dynamic>{
          'id': 'new1',
          'title': '打车',
          'amount': 1234, // 新格式：分
          'date': '2024-06-01T14:00:00.000',
          'type': 'expense',
          'category': '交通',
        };

        final t = Transaction.fromJson(json);

        expect(t.amount, 1234);
        expect(t.amountYuan, closeTo(12.34, 0.001));
      });

      test('int 0 分', () {
        final json = <String, dynamic>{
          'id': 'new2',
          'title': '免费',
          'amount': 0,
          'date': '2024-06-01T00:00:00.000',
          'type': 'expense',
          'category': '其他',
        };

        final t = Transaction.fromJson(json);

        expect(t.amount, 0);
        expect(t.amountYuan, 0.0);
      });
    });

    group('amountYuan getter', () {
      test('1234 分 -> 12.34 元', () {
        expect(testTransaction.amountYuan, closeTo(25.0, 0.001));
      });

      test('1 分 -> 0.01 元', () {
        final t = Transaction(
          id: 'x',
          title: 'x',
          amount: 1,
          date: DateTime.now(),
          type: TransactionType.expense,
          category: '其他',
        );
        expect(t.amountYuan, closeTo(0.01, 0.001));
      });

      test('999999 分 -> 9999.99 元', () {
        final t = Transaction(
          id: 'x',
          title: 'x',
          amount: 999999,
          date: DateTime.now(),
          type: TransactionType.income,
          category: '工资',
        );
        expect(t.amountYuan, closeTo(9999.99, 0.001));
      });
    });

    group('amountDisplay getter', () {
      test('2500 分显示 "25.00"', () {
        expect(testTransaction.amountDisplay, '25.00');
      });

      test('1 分显示 "0.01"', () {
        final t = Transaction(
          id: 'x',
          title: 'x',
          amount: 1,
          date: DateTime.now(),
          type: TransactionType.expense,
          category: '其他',
        );
        expect(t.amountDisplay, '0.01');
      });

      test('0 分显示 "0.00"', () {
        final t = Transaction(
          id: 'x',
          title: 'x',
          amount: 0,
          date: DateTime.now(),
          type: TransactionType.expense,
          category: '其他',
        );
        expect(t.amountDisplay, '0.00');
      });
    });

    group('TransactionType 枚举', () {
      test('枚举包含 income 和 expense', () {
        expect(TransactionType.values.length, 2);
        expect(TransactionType.values, contains(TransactionType.income));
        expect(TransactionType.values, contains(TransactionType.expense));
      });

      test('枚举 name 正确', () {
        expect(TransactionType.income.name, 'income');
        expect(TransactionType.expense.name, 'expense');
      });

      test('fromJson 通过 name 匹配类型', () {
        final json = <String, dynamic>{
          'id': 'x',
          'title': 'x',
          'amount': 100,
          'date': '2024-01-01T00:00:00.000',
          'type': 'income',
          'category': '工资',
        };
        final t = Transaction.fromJson(json);
        expect(t.type, TransactionType.income);
      });
    });
  });
}
