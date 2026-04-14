import 'package:flutter/foundation.dart';
import 'package:hive/hive.dart';

/// 同步队列操作类型
enum SyncOperationType {
  /// 新增交易
  add,

  /// 更新交易
  update,

  /// 删除交易
  delete,
}

/// 同步队列条目
///
/// 记录一次因网络不通而未能同步的操作。
/// 持久化到 Hive，App 重启后仍然保留。
class SyncQueueEntry {
  /// 唯一 ID（UUID），用于标识和移除条目
  final String id;

  /// 操作类型：新增 / 更新 / 删除
  final SyncOperationType type;

  /// 关联的交易 ID（delete 时使用）
  final String? transactionId;

  /// 交易 JSON 数据（add / update 时使用）
  final Map<String, dynamic>? transactionData;

  /// 条目创建时间
  final DateTime createdAt;

  /// 创建同步队列条目
  ///
  /// @param id 唯一标识（UUID）
  /// @param type 操作类型
  /// @param transactionId 关联的交易 ID，delete 时必填
  /// @param transactionData 交易 JSON，add/update 时必填
  /// @param createdAt 创建时间，默认为当前时间
  SyncQueueEntry({
    required this.id,
    required this.type,
    this.transactionId,
    this.transactionData,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  /// 从 JSON 反序列化
  factory SyncQueueEntry.fromJson(Map<String, dynamic> json) {
    return SyncQueueEntry(
      id: json['id'] as String,
      type: SyncOperationType.values.firstWhere(
        (e) => e.name == json['type'] as String,
      ),
      transactionId: json['transactionId'] as String?,
      transactionData: json['transactionData'] as Map<String, dynamic>?,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  /// 序列化为 JSON
  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.name,
    'transactionId': transactionId,
    'transactionData': transactionData,
    'createdAt': createdAt.toIso8601String(),
  };
}

/// 同步队列
///
/// 使用 Hive 持久化待同步的操作队列。
/// 接口不通时操作入队，接口恢复后自动消费。
///
/// 存储结构：
/// - Hive box 名称：`sync_queue`
/// - key：`entry.id`（String）
/// - value：`entry.toJson()`（Map<String, dynamic>）
class SyncQueue {
  static const String _boxName = 'sync_queue';

  Box? _box;

  /// 初始化同步队列，打开 Hive box
  ///
  /// 必须在使用其他方法之前调用。
  Future<void> init() async {
    _box = await Hive.openBox(_boxName);
  }

  /// 获取所有待同步条目（按创建时间升序排列）
  ///
  /// @returns 待同步条目列表，队列为空时返回空列表
  List<SyncQueueEntry> getAll() {
    if (_box == null) {
      debugPrint('SyncQueue: 未初始化，请先调用 init()');
      return [];
    }

    final entries = <SyncQueueEntry>[];
    for (final key in _box!.keys) {
      final raw = _box!.get(key);
      if (raw is Map<String, dynamic>) {
        entries.add(SyncQueueEntry.fromJson(raw));
      }
    }

    // 按创建时间升序排列，先入先出
    entries.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return entries;
  }

  /// 将操作入队
  ///
  /// @param entry 待同步的操作条目
  Future<void> add(SyncQueueEntry entry) async {
    if (_box == null) {
      debugPrint('SyncQueue: 未初始化，无法入队');
      return;
    }

    await _box!.put(entry.id, entry.toJson());
    debugPrint('SyncQueue: 操作已入队 [${entry.type.name}], id=${entry.id}');
  }

  /// 移除指定条目（同步成功后调用）
  ///
  /// @param id 要移除的条目 ID
  Future<void> remove(String id) async {
    if (_box == null) {
      debugPrint('SyncQueue: 未初始化，无法出队');
      return;
    }

    await _box!.delete(id);
    debugPrint('SyncQueue: 条目已移除, id=$id');
  }

  /// 清空所有待同步条目
  Future<void> clear() async {
    if (_box == null) {
      debugPrint('SyncQueue: 未初始化，无法清空');
      return;
    }

    await _box!.clear();
    debugPrint('SyncQueue: 队列已清空');
  }

  /// 获取待同步数量
  ///
  /// @returns 队列中待同步的条目数量
  int get pendingCount => _box?.length ?? 0;
}
