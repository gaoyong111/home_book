import 'package:flutter/material.dart';

/// 分类模型
///
/// 表示一个记账分类，包含名称、emoji 图标、颜色和收支类型。
/// 相同 [name] + [isExpense] 的分类视为同一个分类（用于 [==] 和 [hashCode]）。
class Category {
  /// 分类名称（如"餐饮"、"交通"）
  final String name;

  /// 分类对应的 emoji 图标
  final String emoji;

  /// 分类显示颜色
  final Color color;

  /// 是否为支出分类（true = 支出，false = 收入）
  final bool isExpense;

  const Category({
    required this.name,
    required this.emoji,
    required this.color,
    required this.isExpense,
  });

  /// 创建一个副本，可选择性覆盖部分字段
  ///
  /// [isExpense] 不可修改，始终保留原值。
  ///
  /// @param name 新的分类名称（null 则保留原值）
  /// @param emoji 新的 emoji（null 则保留原值）
  /// @param color 新的颜色（null 则保留原值）
  /// @returns 新的 Category 实例
  Category copyWith({String? name, String? emoji, Color? color}) {
    return Category(
      name: name ?? this.name,
      emoji: emoji ?? this.emoji,
      color: color ?? this.color,
      isExpense: isExpense,
    );
  }

  /// 将分类序列化为 JSON
  ///
  /// @returns 包含 name、emoji、color（int 值）、isExpense 的 Map
  Map<String, dynamic> toJson() => {
    'name': name,
    'emoji': emoji,
    'color': color.value,
    'isExpense': isExpense,
  };

  /// 从 JSON 反序列化分类
  ///
  /// @param json 包含 name、emoji、color、isExpense 字段的 Map
  /// @returns Category 实例
  factory Category.fromJson(Map<String, dynamic> json) => Category(
    name: json['name'],
    emoji: json['emoji'],
    color: Color(json['color']),
    isExpense: json['isExpense'],
  );

  /// 判断两个分类是否相等
  ///
  /// 基于 [name] 和 [isExpense] 判断，emoji 和 color 不参与比较。
  @override
  bool operator ==(Object other) =>
    identical(this, other) ||
    other is Category &&
    runtimeType == other.runtimeType &&
    name == other.name &&
    isExpense == other.isExpense;

  /// 基于 [name] 和 [isExpense] 计算哈希值
  @override
  int get hashCode => name.hashCode ^ isExpense.hashCode;
}

/// 支出分类预设
final List<Category> defaultExpenseCategories = [
  Category(name: '餐饮', emoji: '🍜', color: const Color(0xFF10B981), isExpense: true),
  Category(name: '交通', emoji: '🚗', color: const Color(0xFF3B82F6), isExpense: true),
  Category(name: '购物', emoji: '🛒', color: const Color(0xFFF59E0B), isExpense: true),
  Category(name: '娱乐', emoji: '🎮', color: const Color(0xFF8B5CF6), isExpense: true),
  Category(name: '医疗', emoji: '💊', color: const Color(0xFFEF4444), isExpense: true),
  Category(name: '教育', emoji: '📚', color: const Color(0xFF06B6D4), isExpense: true),
  Category(name: '房租', emoji: '🏠', color: const Color(0xFF6366F1), isExpense: true),
  Category(name: '服饰', emoji: '👔', color: const Color(0xFFF97316), isExpense: true),
  Category(name: '美容', emoji: '💄', color: const Color(0xFFEC4899), isExpense: true),
  Category(name: '日用', emoji: '🧴', color: const Color(0xFF84CC16), isExpense: true),
  Category(name: '通讯', emoji: '📱', color: const Color(0xFF14B8A6), isExpense: true),
  Category(name: '旅行', emoji: '✈️', color: const Color(0xFF0EA5E9), isExpense: true),
  Category(name: '其他', emoji: '📦', color: const Color(0xFF64748B), isExpense: true),
];

/// 收入分类预设
final List<Category> defaultIncomeCategories = [
  Category(name: '工资', emoji: '💰', color: const Color(0xFF10B981), isExpense: false),
  Category(name: '奖金', emoji: '🎁', color: const Color(0xFFF59E0B), isExpense: false),
  Category(name: '投资', emoji: '📈', color: const Color(0xFF6366F1), isExpense: false),
  Category(name: '兼职', emoji: '💼', color: const Color(0xFF3B82F6), isExpense: false),
  Category(name: '理财', emoji: '💎', color: const Color(0xFF8B5CF6), isExpense: false),
  Category(name: '兑换', emoji: '🎫', color: const Color(0xFF06B6D4), isExpense: false),
  Category(name: '其他', emoji: '💵', color: const Color(0xFF64748B), isExpense: false),
];

/// 所有 emoji 选项
const List<String> emojiOptions = [
  '🍜', '🚗', '🛒', '🎮', '💊', '📚', '🏠', '👔', '💄', '🧴',
  '📱', '✈️', '📦', '💰', '🎁', '📈', '💼', '💎', '🎫', '💵',
  '☕', '🍕', '🎬', '🎵', '🏋️', '🛠️', '🎨', '📷', '🎓', '💪',
];

/// 所有颜色选项
const List<Color> colorOptions = [
  Color(0xFF10B981), // 绿
  Color(0xFF3B82F6), // 蓝
  Color(0xFFF59E0B), // 橙
  Color(0xFF8B5CF6), // 紫
  Color(0xFFEF4444), // 红
  Color(0xFF06B6D4), // 青
  Color(0xFFEC4899), // 粉
  Color(0xFF6366F1), // 靛
  Color(0xFFF97316), // 深橙
  Color(0xFF84CC16), // 亮绿
  Color(0xFF14B8A6), // 蓝绿
  Color(0xFF0EA5E9), // 天蓝
];
