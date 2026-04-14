/// Category 模型单元测试
///
/// 测试范围：
/// - Category 创建正确性
/// - copyWith 方法选择性覆盖字段
/// - == 和 hashCode 基于 name + isExpense（不包含 emoji/color）
/// - defaultExpenseCategories 和 defaultIncomeCategories 非空

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_book/models/category.dart';

void main() {
  group('Category', () {
    group('创建', () {
      test('正确创建支出分类', () {
        final cat = Category(
          name: '餐饮',
          emoji: '🍜',
          color: const Color(0xFF10B981),
          isExpense: true,
        );

        expect(cat.name, '餐饮');
        expect(cat.emoji, '🍜');
        expect(cat.color, const Color(0xFF10B981));
        expect(cat.isExpense, true);
      });

      test('正确创建收入分类', () {
        final cat = Category(
          name: '工资',
          emoji: '💰',
          color: const Color(0xFF10B981),
          isExpense: false,
        );

        expect(cat.name, '工资');
        expect(cat.isExpense, false);
      });
    });

    group('copyWith', () {
      final original = Category(
        name: '餐饮',
        emoji: '🍜',
        color: const Color(0xFF10B981),
        isExpense: true,
      );

      test('不传参数时保留所有原值', () {
        final copy = original.copyWith();

        expect(copy.name, original.name);
        expect(copy.emoji, original.emoji);
        expect(copy.color, original.color);
        expect(copy.isExpense, original.isExpense);
      });

      test('覆盖 name', () {
        final copy = original.copyWith(name: '美食');

        expect(copy.name, '美食');
        expect(copy.emoji, original.emoji);
        expect(copy.color, original.color);
        expect(copy.isExpense, original.isExpense);
      });

      test('覆盖 emoji', () {
        final copy = original.copyWith(emoji: '🍕');

        expect(copy.name, original.name);
        expect(copy.emoji, '🍕');
      });

      test('覆盖 color', () {
        final newColor = const Color(0xFFFF0000);
        final copy = original.copyWith(color: newColor);

        expect(copy.color, newColor);
        expect(copy.name, original.name);
      });

      test('同时覆盖多个字段', () {
        final copy = original.copyWith(
          name: '美食',
          emoji: '🍕',
          color: const Color(0xFFFF0000),
        );

        expect(copy.name, '美食');
        expect(copy.emoji, '🍕');
        expect(copy.color, const Color(0xFFFF0000));
        expect(copy.isExpense, true); // isExpense 不可修改
      });

      test('isExpense 始终保留原值（copyWith 不接受 isExpense 参数）', () {
        final copy = original.copyWith(name: '工资');

        expect(copy.isExpense, true);
      });
    });

    group('== 和 hashCode', () {
      test('name 和 isExpense 相同则相等', () {
        final a = Category(
          name: '餐饮',
          emoji: '🍜',
          color: const Color(0xFF10B981),
          isExpense: true,
        );
        final b = Category(
          name: '餐饮',
          emoji: '🍕', // emoji 不同
          color: const Color(0xFFFF0000), // color 不同
          isExpense: true,
        );

        expect(a == b, true);
        expect(a.hashCode, b.hashCode);
      });

      test('name 不同则不相等', () {
        final a = Category(
          name: '餐饮',
          emoji: '🍜',
          color: const Color(0xFF10B981),
          isExpense: true,
        );
        final b = Category(
          name: '交通',
          emoji: '🍜',
          color: const Color(0xFF10B981),
          isExpense: true,
        );

        expect(a == b, false);
      });

      test('isExpense 不同则不相等', () {
        final a = Category(
          name: '其他',
          emoji: '📦',
          color: const Color(0xFF64748B),
          isExpense: true,
        );
        final b = Category(
          name: '其他',
          emoji: '💵',
          color: const Color(0xFF64748B),
          isExpense: false,
        );

        expect(a == b, false);
      });

      test('identical 返回 true', () {
        final cat = Category(
          name: '餐饮',
          emoji: '🍜',
          color: const Color(0xFF10B981),
          isExpense: true,
        );

        expect(cat == cat, true);
      });

      test('与非 Category 对象比较返回 false', () {
        final cat = Category(
          name: '餐饮',
          emoji: '🍜',
          color: const Color(0xFF10B981),
          isExpense: true,
        );

        expect(cat == '餐饮', false);
        expect(cat == 42, false);
      });
    });

    group('toJson / fromJson', () {
      test('序列化与反序列化一致', () {
        final cat = Category(
          name: '餐饮',
          emoji: '🍜',
          color: const Color(0xFF10B981),
          isExpense: true,
        );

        final json = cat.toJson();
        final restored = Category.fromJson(json);

        expect(restored.name, cat.name);
        expect(restored.emoji, cat.emoji);
        expect(restored.color, cat.color);
        expect(restored.isExpense, cat.isExpense);
      });

      test('toJson 包含正确的字段', () {
        final cat = Category(
          name: '工资',
          emoji: '💰',
          color: const Color(0xFF3B82F6),
          isExpense: false,
        );

        final json = cat.toJson();

        expect(json['name'], '工资');
        expect(json['emoji'], '💰');
        expect(json['color'], 0xFF3B82F6);
        expect(json['isExpense'], false);
      });
    });

    group('默认分类列表', () {
      test('defaultExpenseCategories 非空且包含 13 个', () {
        expect(defaultExpenseCategories, isNotEmpty);
        expect(defaultExpenseCategories.length, 13);
      });

      test('defaultExpenseCategories 全部为支出分类', () {
        for (final cat in defaultExpenseCategories) {
          expect(cat.isExpense, true);
        }
      });

      test('defaultIncomeCategories 非空且包含 7 个', () {
        expect(defaultIncomeCategories, isNotEmpty);
        expect(defaultIncomeCategories.length, 7);
      });

      test('defaultIncomeCategories 全部为收入分类', () {
        for (final cat in defaultIncomeCategories) {
          expect(cat.isExpense, false);
        }
      });

      test('默认分类名称不重复（支出内部）', () {
        final names = defaultExpenseCategories.map((c) => c.name).toSet();
        expect(names.length, defaultExpenseCategories.length);
      });

      test('默认分类名称不重复（收入内部）', () {
        final names = defaultIncomeCategories.map((c) => c.name).toSet();
        expect(names.length, defaultIncomeCategories.length);
      });
    });
  });
}
