import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/transaction.dart';

/// 交易数据仓库
///
/// 封装 Hive 持久化操作，提供 CRUD 接口。
/// 初始化时自动从 SharedPreferences 迁移旧数据。
class TransactionRepository {
  static const String _boxName = 'transactions';
  static const String _spKey = 'transactions';
  static const String _migratedKey = 'hive_migration_done';

  Box? _box;

  /// 初始化 Hive box，并自动从 SharedPreferences 迁移旧数据
  ///
  /// @returns 初始化完成后的 Future
  Future<void> init() async {
    _box = await Hive.openBox(_boxName);

    // 检查是否已完成迁移
    final prefs = await SharedPreferences.getInstance();
    final migrated = prefs.getBool(_migratedKey) ?? false;

    if (!migrated) {
      await _migrateFromSharedPreferences(prefs);
      await prefs.setBool(_migratedKey, true);
    }
  }

  /// 从 SharedPreferences 迁移旧数据到 Hive
  ///
  /// 旧数据格式：JSON 字符串（数组），存储在 SharedPreferences 的 'transactions' key 下。
  /// 迁移后逐条写入 Hive box，并清除 SharedPreferences 中的旧数据。
  ///
  /// @param prefs SharedPreferences 实例
  Future<void> _migrateFromSharedPreferences(SharedPreferences prefs) async {
    final data = prefs.getString(_spKey);
    if (data == null || data.isEmpty) {
      return;
    }

    try {
      final list = jsonDecode(data) as List;
      for (final item in list) {
        final map = item as Map<String, dynamic>;
        final id = map['id'] as String;
        await _box!.put(id, map);
      }
      debugPrint('TransactionRepository: 迁移了 ${list.length} 条旧数据到 Hive');
    } catch (e) {
      debugPrint('TransactionRepository: 迁移旧数据失败 - $e');
    }

    // 清除 SharedPreferences 中的旧数据
    await prefs.remove(_spKey);
  }

  /// 获取所有交易记录
  ///
  /// @returns 交易列表，按 Hive 存储顺序返回
  List<Transaction> getAll() {
    if (_box == null) {
      return [];
    }

    final transactions = <Transaction>[];
    for (final key in _box!.keys) {
      final map = _box!.get(key);
      if (map is Map<String, dynamic>) {
        transactions.add(Transaction.fromJson(map));
      }
    }
    return transactions;
  }

  /// 添加一笔交易
  ///
  /// @param transaction 要添加的交易对象
  Future<void> add(Transaction transaction) async {
    await _box!.put(transaction.id, transaction.toJson());
  }

  /// 更新一笔交易
  ///
  /// @param transaction 要更新的交易对象（通过 id 匹配）
  Future<void> update(Transaction transaction) async {
    await _box!.put(transaction.id, transaction.toJson());
  }

  /// 根据 ID 删除交易
  ///
  /// @param id 要删除的交易 ID
  Future<void> delete(String id) async {
    await _box!.delete(id);
  }

  /// 清空所有交易数据
  Future<void> deleteAll() async {
    await _box!.clear();
  }
}
