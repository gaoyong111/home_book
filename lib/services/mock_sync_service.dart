import 'dart:developer' as developer;

import 'sync_service.dart';
import '../models/transaction.dart';

/// Mock 同步服务
///
/// 用于开发和测试阶段，模拟同步行为。
/// 所有操作仅打印日志，不进行实际网络请求。
/// push/pull 操作包含 1 秒模拟延迟，让用户能感知到"正在同步"。
///
/// 通过 [shouldFail] 属性可以模拟网络不通的场景，
/// 用于测试离线编辑 + 自动同步功能。
class MockSyncService implements SyncService {
  /// 是否模拟网络失败
  ///
  /// 设置为 true 后，push 和 pull 会抛出异常，
  /// 用于测试离线编辑和队列暂存功能。
  bool shouldFail = false;

  @override
  Future<SyncResult> push(List<Transaction> transactions) async {
    developer.log(
      'MockSyncService.push: ${transactions.length} 条交易待同步',
      name: 'SyncService',
    );

    // 模拟网络延迟
    await Future.delayed(const Duration(seconds: 1));

    // 模拟网络失败
    if (shouldFail) {
      throw Exception('网络连接失败（Mock）');
    }

    return SyncResult(
      status: SyncStatus.success,
      message: '同步成功（Mock）',
      syncedAt: DateTime.now(),
    );
  }

  @override
  Future<SyncResult> pull() async {
    developer.log(
      'MockSyncService.pull: 拉取远程数据',
      name: 'SyncService',
    );

    // 模拟网络延迟
    await Future.delayed(const Duration(seconds: 1));

    // 模拟网络失败
    if (shouldFail) {
      throw Exception('网络连接失败（Mock）');
    }

    return SyncResult(
      status: SyncStatus.success,
      message: '拉取成功（Mock），无新数据',
      transactions: [],
      syncedAt: DateTime.now(),
    );
  }

  @override
  Transaction resolveConflict(Transaction local, Transaction remote) {
    developer.log(
      'MockSyncService.resolveConflict: '
      'local=${local.id}, remote=${remote.id} -> 保留本地版本',
      name: 'SyncService',
    );
    return local;
  }
}
