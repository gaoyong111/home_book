import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../models/transaction.dart';
import '../repositories/transaction_repository.dart';
import '../services/sync_queue.dart';
import '../services/sync_service.dart';

/// 交易数据管理 - 提供交易列表的增删查改
///
/// 只负责数据持有和 CRUD 通知。
/// 筛选逻辑见 [TransactionFilter]，统计逻辑见 [TransactionStats]。
/// 可选注入 [SyncService] 实现多设备同步。
///
/// 当同步服务不可用时，变更操作会暂存到 [SyncQueue]，
/// 接口恢复后自动消费队列完成同步。
class TransactionProvider extends ChangeNotifier {
  final TransactionRepository _repository;

  /// 可选的同步服务，注入后会在数据变更时自动推送
  final SyncService? _syncService;

  /// 同步队列，用于暂存因网络不通而未能同步的操作
  final SyncQueue _syncQueue;

  /// UUID 生成器
  final _uuid = const Uuid();

  List<Transaction> _transactions = [];

  /// 是否正在加载数据
  bool isLoading = false;

  /// 是否发生错误
  bool hasError = false;

  /// 是否正在同步
  bool isSyncing = false;

  /// 最近一次同步结果的消息
  String? syncMessage;

  /// 创建交易数据管理器
  ///
  /// @param repository 交易数据仓库实例
  /// @param syncService 可选的同步服务实例，注入后数据变更会自动推送
  /// @param syncQueue 同步队列实例，用于暂存离线操作
  TransactionProvider({
    required TransactionRepository repository,
    SyncService? syncService,
    required SyncQueue syncQueue,
  })  : _repository = repository,
        _syncService = syncService,
        _syncQueue = syncQueue;

  /// 获取全部交易列表（不可修改）
  List<Transaction> get transactions => List.unmodifiable(_transactions);

  /// 获取所有出现过的分类集合
  Set<String> get allCategories {
    final cats = <String>{};
    for (var t in _transactions) {
      cats.add(t.category);
    }
    return cats;
  }

  /// 获取待同步的操作数量
  ///
  /// UI 可据此显示"待同步"提示。
  int get pendingSyncCount => _syncQueue.pendingCount;

  /// 从仓库加载交易数据
  Future<void> loadTransactions() async {
    isLoading = true;
    hasError = false;
    notifyListeners();

    try {
      _transactions = _repository.getAll();
    } catch (e) {
      hasError = true;
      debugPrint('TransactionProvider: 加载交易数据失败 - $e');
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// 添加一笔交易并持久化
  ///
  /// 先执行本地操作，然后尝试推送。
  /// 推送失败时将操作入队，等待接口恢复后自动同步。
  ///
  /// @param transaction 要添加的交易对象
  Future<void> addTransaction(Transaction transaction) async {
    await _repository.add(transaction);
    _transactions.add(transaction);
    notifyListeners();
    await _tryPushWithQueue(SyncOperationType.add, transaction);
  }

  /// 更新一笔交易并持久化
  ///
  /// 先执行本地操作，然后尝试推送。
  /// 推送失败时将操作入队，等待接口恢复后自动同步。
  ///
  /// @param transaction 要更新的交易对象（通过 id 匹配）
  Future<void> updateTransaction(Transaction transaction) async {
    await _repository.update(transaction);
    final index = _transactions.indexWhere((t) => t.id == transaction.id);
    if (index != -1) {
      _transactions[index] = transaction;
    }
    notifyListeners();
    await _tryPushWithQueue(SyncOperationType.update, transaction);
  }

  /// 根据 ID 删除交易并持久化
  ///
  /// 先执行本地操作，然后尝试推送。
  /// 推送失败时将操作入队，等待接口恢复后自动同步。
  ///
  /// @param id 要删除的交易 ID
  Future<void> deleteTransaction(String id) async {
    // 删除前先找到交易对象（入队时需要 transactionId）
    final transaction = _transactions.where((t) => t.id == id).firstOrNull;

    await _repository.delete(id);
    _transactions.removeWhere((t) => t.id == id);
    notifyListeners();

    // delete 操作入队时只需要 transactionId
    await _tryPushWithQueue(SyncOperationType.delete, transaction);
  }

  /// 清空所有交易数据并持久化
  ///
  /// 清空完成后，如果已注入 [SyncService]，会自动将变更推送到远程。
  /// 注意：清空操作不入队，因为无法在离线时恢复已清空的数据。
  Future<void> deleteAll() async {
    await _repository.deleteAll();
    _transactions.clear();
    notifyListeners();
    await _tryPush();
  }

  /// 手动触发同步
  ///
  /// 先推送本地数据到服务器，再从服务器拉取远程数据。
  /// 推送成功后自动消费同步队列中的暂存操作。
  /// 拉取到的数据会与本地数据合并（相同 id 的交易覆盖本地版本）。
  /// 同步过程中 [isSyncing] 为 true，UI 可据此显示加载状态。
  ///
  /// @returns 同步结果，包含状态和消息
  Future<SyncResult> sync() async {
    if (_syncService == null) {
      return SyncResult(
        status: SyncStatus.error,
        message: '未配置同步服务',
      );
    }

    isSyncing = true;
    syncMessage = '正在同步...';
    notifyListeners();

    try {
      // 先推送本地数据
      final pushResult = await _syncService!.push(_transactions);
      if (pushResult.status == SyncStatus.error) {
        syncMessage = pushResult.message ?? '推送失败';
        return pushResult;
      }

      // 推送成功后，消费队列中的暂存操作
      await _consumeQueue();

      // 再拉取远程数据
      final pullResult = await _syncService!.pull();
      if (pullResult.status == SyncStatus.error) {
        syncMessage = pullResult.message ?? '拉取失败';
        return pullResult;
      }

      // 合并远程数据
      final remoteTransactions = pullResult.transactions ?? [];
      if (remoteTransactions.isNotEmpty) {
        _mergeRemoteData(remoteTransactions);
      }

      syncMessage = pullResult.message ?? '同步完成';
      return pullResult;
    } catch (e) {
      syncMessage = '同步异常: $e';
      return SyncResult(
        status: SyncStatus.error,
        message: syncMessage,
      );
    } finally {
      isSyncing = false;
      notifyListeners();
    }
  }

  /// 清空同步队列
  ///
  /// 仅用于 UI 上的"清除待同步队列"操作。
  Future<void> clearSyncQueue() async {
    await _syncQueue.clear();
    notifyListeners();
  }

  /// 尝试推送数据到远程（静默失败，不影响主流程）
  ///
  /// 用于不需要入队的场景（如 deleteAll）。
  Future<void> _tryPush() async {
    if (_syncService == null) return;
    try {
      await _syncService!.push(_transactions);
    } catch (e) {
      // 静默失败，仅打印日志
      debugPrint('TransactionProvider: 自动同步推送失败 - $e');
    }
  }

  /// 尝试推送数据到远程，失败时将操作入队
  ///
  /// 推送成功则正常返回；推送失败时将操作信息写入 [SyncQueue]，
  /// 并通过 [notifyListeners()] 更新 UI 上的待同步数量。
  ///
  /// @param type 操作类型（add / update / delete）
  /// @param transaction 关联的交易对象，delete 时可为 null
  Future<void> _tryPushWithQueue(
    SyncOperationType type,
    Transaction? transaction,
  ) async {
    if (_syncService == null) return;
    try {
      await _syncService!.push(_transactions);
    } catch (e) {
      debugPrint('TransactionProvider: 推送失败，操作已入队 - $e');
      await _syncQueue.add(SyncQueueEntry(
        id: _uuid.v4(),
        type: type,
        transactionId: transaction?.id,
        transactionData: transaction?.toJson(),
        createdAt: DateTime.now(),
      ));
      notifyListeners();
    }
  }

  /// 消费同步队列中的暂存操作
  ///
  /// 按入队顺序逐条推送，全部成功后清空队列。
  /// 某条失败时停止消费，保留剩余条目等待下次同步。
  Future<void> _consumeQueue() async {
    if (_syncService == null) return;

    final entries = _syncQueue.getAll();
    if (entries.isEmpty) return;

    debugPrint('TransactionProvider: 开始消费同步队列，共 ${entries.length} 条');

    for (final entry in entries) {
      try {
        await _syncService!.push(_transactions);
        await _syncQueue.remove(entry.id);
      } catch (e) {
        debugPrint('TransactionProvider: 队列消费失败，停止消费 - $e');
        break;
      }
    }

    notifyListeners();
  }

  /// 合并远程数据到本地列表
  ///
  /// 策略：相同 id 的交易使用远程版本覆盖，新的 id 追加到列表。
  /// 如果存在冲突，调用 [SyncService.resolveConflict] 解决。
  ///
  /// @param remoteTransactions 从服务器拉取到的交易列表
  void _mergeRemoteData(List<Transaction> remoteTransactions) {
    for (final remote in remoteTransactions) {
      final localIndex =
          _transactions.indexWhere((t) => t.id == remote.id);
      if (localIndex != -1) {
        // 存在冲突，使用同步服务的冲突解决策略
        final resolved = _syncService?.resolveConflict(
          _transactions[localIndex],
          remote,
        );
        if (resolved != null) {
          _transactions[localIndex] = resolved;
        }
      } else {
        // 新数据，直接追加
        _transactions.add(remote);
      }
    }
    // 持久化合并后的数据
    for (final t in _transactions) {
      _repository.update(t);
    }
    notifyListeners();
  }
}
