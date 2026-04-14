/// ExportService 导出服务单元测试
///
/// 测试范围：
/// - exportToJson 输出合法 JSON
/// - exportToCsv 输出合法 CSV（有 BOM 头）
/// - exportToCsv 金额为元（除以 100）

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:home_book/models/transaction.dart';
import 'package:home_book/services/export_service.dart';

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
    _makeTx(
      id: '1',
      title: '午餐',
      amount: 2500, // 25.00 元
      date: DateTime(2024, 6, 15, 12, 30),
      type: TransactionType.expense,
      category: '餐饮',
    ),
    _makeTx(
      id: '2',
      title: '工资',
      amount: 100000, // 1000.00 元
      date: DateTime(2024, 6, 1),
      type: TransactionType.income,
      category: '工资',
    ),
    _makeTx(
      id: '3',
      title: '打车回家',
      amount: 1500, // 15.00 元
      date: DateTime(2024, 6, 15, 18, 0),
      type: TransactionType.expense,
      category: '交通',
    ),
  ];

  group('ExportService', () {
    group('exportToJson', () {
      test('输出合法 JSON 字符串', () {
        final jsonStr = ExportService.exportToJson(transactions);

        // 不应抛出异常
        final parsed = jsonDecode(jsonStr) as List;
        expect(parsed, isA<List>());
        expect(parsed.length, 3);
      });

      test('JSON 包含正确的字段', () {
        final jsonStr = ExportService.exportToJson(transactions);
        final parsed = jsonDecode(jsonStr) as List;
        final first = parsed[0] as Map<String, dynamic>;

        expect(first['id'], '1');
        expect(first['title'], '午餐');
        expect(first['amount'], 2500);
        expect(first['type'], 'expense');
        expect(first['category'], '餐饮');
      });

      test('JSON 金额保持为分（int）', () {
        final jsonStr = ExportService.exportToJson(transactions);
        final parsed = jsonDecode(jsonStr) as List;

        expect(parsed[0]['amount'], 2500);
        expect(parsed[1]['amount'], 100000);
        expect(parsed[2]['amount'], 1500);
      });

      test('空列表输出空数组 JSON', () {
        final jsonStr = ExportService.exportToJson([]);

        final parsed = jsonDecode(jsonStr) as List;
        expect(parsed, isEmpty);
      });

      test('JSON 格式化缩进正确', () {
        final jsonStr = ExportService.exportToJson(transactions);

        // 自定义 pretty-print 使用 4 空格缩进
        expect(jsonStr.contains('    '), true);
      });
    });

    group('exportToCsv', () {
      test('输出以 BOM 头开头', () {
        final csv = ExportService.exportToCsv(transactions);

        // UTF-8 BOM: EF BB BF
        expect(csv.codeUnitAt(0), 0xFEFF);
      });

      test('包含正确的表头', () {
        final csv = ExportService.exportToCsv(transactions);

        expect(csv.contains('日期,类型,分类,金额(元),备注'), true);
      });

      test('金额为元（除以 100）', () {
        final csv = ExportService.exportToCsv(transactions);

        // 2500 分 -> 25.00 元
        expect(csv.contains('25.00'), true);
        // 100000 分 -> 1000.00 元
        expect(csv.contains('1000.00'), true);
        // 1500 分 -> 15.00 元
        expect(csv.contains('15.00'), true);
      });

      test('类型显示为中文', () {
        final csv = ExportService.exportToCsv(transactions);

        expect(csv.contains('支出'), true);
        expect(csv.contains('收入'), true);
      });

      test('日期格式为 YYYY-MM-DD', () {
        final csv = ExportService.exportToCsv(transactions);

        expect(csv.contains('2024-06-15'), true);
        expect(csv.contains('2024-06-01'), true);
      });

      test('空列表只有 BOM + 表头', () {
        final csv = ExportService.exportToCsv([]);

        // BOM + header + newline
        expect(csv, '\uFEFF日期,类型,分类,金额(元),备注\n');
      });

      test('备注含逗号时正确转义', () {
        final txs = [
          _makeTx(
            id: 'x',
            title: '午餐,外卖',
            amount: 1000,
            date: DateTime(2024, 1, 1),
            type: TransactionType.expense,
            category: '餐饮',
          ),
        ];

        final csv = ExportService.exportToCsv(txs);

        // 包含逗号的字段应用双引号包裹
        expect(csv.contains('"午餐,外卖"'), true);
      });

      test('备注含引号时正确转义', () {
        final txs = [
          _makeTx(
            id: 'x',
            title: '他说"好吃"',
            amount: 1000,
            date: DateTime(2024, 1, 1),
            type: TransactionType.expense,
            category: '餐饮',
          ),
        ];

        final csv = ExportService.exportToCsv(txs);

        // 内部引号应双写
        expect(csv.contains('"他说""好吃"""'), true);
      });

      test('CSV 行数 = 表头 + 数据行数', () {
        final csv = ExportService.exportToCsv(transactions);
        // 去掉 BOM 后按换行分割
        final withoutBom = csv.substring(1);
        final lines = withoutBom.split('\n');

        // 表头 + 3 行数据 + 末尾空行（join 产生）
        expect(lines.length, 5);
      });
    });
  });
}
