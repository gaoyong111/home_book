import '../models/transaction.dart';

/// 同步状态枚举
///
/// 表示一次同步操作的最终结果类型。
enum SyncStatus {
  /// 同步成功
  success,

  /// 同步失败（网络错误、服务器错误等）
  error,

  /// 存在数据冲突，需要用户介入
  conflict,
}

/// 同步服务抽象接口
///
/// 定义多设备数据同步协议。
/// 当前使用 [MockSyncService] 实现，后续替换为真实 API 服务。
///
/// 实现此接口时需要处理：
/// - 数据推送：将本地变更上传到服务器
/// - 数据拉取：从服务器获取其他设备的变更
/// - 冲突解决：当同一笔交易在两台设备上被修改时，需要决定保留哪个版本
abstract class SyncService {
  /// 推送本地数据到服务器
  ///
  /// 将指定的交易列表上传到远程服务器。
  /// 调用方应确保传入的交易数据是完整的、已持久化的。
  ///
  /// @param transactions 需要同步的交易列表
  /// @returns [SyncResult] 包含同步状态和附加信息
  Future<SyncResult> push(List<Transaction> transactions);

  /// 从服务器拉取远程数据
  ///
  /// 获取其他设备上产生的交易变更。
  /// 返回的 [SyncResult.transactions] 包含拉取到的交易列表，
  /// 调用方需自行处理合并逻辑（新增、更新或冲突）。
  ///
  /// @returns [SyncResult] 包含同步状态和拉取到的交易列表
  Future<SyncResult> pull();

  /// 解决冲突
  ///
  /// 当同一笔交易（相同 id）在本地和远程均被修改时调用。
  /// 默认策略为保留本地版本，子类可覆盖此方法实现更复杂的冲突解决策略
  /// （如按时间戳取最新、让用户手动选择等）。
  ///
  /// @param local 本地版本的交易对象
  /// @param remote 远程版本的交易对象
  /// @returns 解决冲突后的交易对象
  Transaction resolveConflict(Transaction local, Transaction remote);
}

/// 同步结果
///
/// 封装一次同步操作的返回信息，包括状态、消息、涉及的交易列表和时间戳。
class SyncResult {
  /// 同步状态
  final SyncStatus status;

  /// 附加信息（如错误详情、成功描述等）
  final String? message;

  /// 本次同步涉及的交易列表（pull 时为拉取到的数据，push 时通常为 null）
  final List<Transaction>? transactions;

  /// 同步完成的时间戳
  final DateTime syncedAt;

  /// 创建同步结果
  ///
  /// @param status 同步状态
  /// @param message 附加信息，可选
  /// @param transactions 涉及的交易列表，可选
  /// @param syncedAt 同步时间戳，默认为当前时间
  SyncResult({
    required this.status,
    this.message,
    this.transactions,
    DateTime? syncedAt,
  }) : syncedAt = syncedAt ?? DateTime.now();
}
