/// SyncService 单元测试
///
/// 测试范围：
/// - SyncResult 创建与默认值
/// - SyncStatus 枚举值完整性
/// - MockSyncService 的 push / pull / resolveConflict 行为
/// - MockSyncService.push 模拟延迟

import 'package:flutter_test/flutter_test.dart';
import 'package:home_book/models/transaction.dart';
import 'package:home_book/services/sync_service.dart';
import 'package:home_book/services/mock_sync_service.dart';

// ---------------------------------------------------------------------------
// 辅助函数
// ---------------------------------------------------------------------------

/// 创建一个用于测试的 Transaction 对象
///
/// @param id 交易唯一标识，默认 'test-1'
/// @param title 交易标题，默认 '测试交易'
/// @param amount 金额（分），默认 1000（10.00 元）
/// @param type 交易类型，默认 expense
Transaction createTestTransaction({
    String id = 'test-1',
    String title = '测试交易',
    int amount = 1000,
    TransactionType type = TransactionType.expense,
}) {
    return Transaction(
        id: id,
        title: title,
        amount: amount,
        date: DateTime(2024, 6, 15, 12, 0),
        type: type,
        category: '测试分类',
    );
}

void main() {
    // =========================================================================
    // SyncResult 测试
    // =========================================================================
    group('SyncResult', () {
        test('创建正确（status、message、transactions、syncedAt）', () {
            final now = DateTime(2024, 6, 15, 12, 0, 0);
            final tx = createTestTransaction();

            final result = SyncResult(
                status: SyncStatus.success,
                message: '测试消息',
                transactions: [tx],
                syncedAt: now,
            );

            expect(result.status, SyncStatus.success);
            expect(result.message, '测试消息');
            expect(result.transactions, isNotNull);
            expect(result.transactions!.length, 1);
            expect(result.transactions!.first.id, 'test-1');
            expect(result.syncedAt, now);
        });

        test('syncedAt 默认为当前时间（不传时）', () {
            final before = DateTime.now();
            final result = SyncResult(status: SyncStatus.success);
            final after = DateTime.now();

            // syncedAt 应落在调用前后之间
            expect(result.syncedAt.isAfter(before.subtract(const Duration(seconds: 1))), isTrue);
            expect(result.syncedAt.isBefore(after.add(const Duration(seconds: 1))), isTrue);
        });

        test('transactions 可为 null', () {
            final result = SyncResult(status: SyncStatus.error);

            expect(result.transactions, isNull);
        });
    });

    // =========================================================================
    // SyncStatus 枚举测试
    // =========================================================================
    group('SyncStatus 枚举', () {
        test('包含 success、error、conflict 三个值', () {
            expect(SyncStatus.values.length, 3);
            expect(SyncStatus.values, contains(SyncStatus.success));
            expect(SyncStatus.values, contains(SyncStatus.error));
            expect(SyncStatus.values, contains(SyncStatus.conflict));
        });
    });

    // =========================================================================
    // MockSyncService 测试
    // =========================================================================
    group('MockSyncService', () {
        late MockSyncService service;

        setUp(() {
            service = MockSyncService();
        });

        group('push', () {
            test('返回 SyncStatus.success', () async {
                final result = await service.push([createTestTransaction()]);

                expect(result.status, SyncStatus.success);
            });

            test('返回的 message 包含 Mock', () async {
                final result = await service.push([createTestTransaction()]);

                expect(result.message, isNotNull);
                expect(result.message!.contains('Mock'), isTrue);
            });

            test('有延迟（至少 500ms）', () async {
                final stopwatch = Stopwatch()..start();
                await service.push([createTestTransaction()]);
                stopwatch.stop();

                expect(stopwatch.elapsedMilliseconds, greaterThanOrEqualTo(500));
            });
        });

        group('pull', () {
            test('返回 SyncStatus.success', () async {
                final result = await service.pull();

                expect(result.status, SyncStatus.success);
            });

            test('返回的 transactions 为空列表', () async {
                final result = await service.pull();

                expect(result.transactions, isNotNull);
                expect(result.transactions!, isEmpty);
            });
        });

        group('resolveConflict', () {
            test('返回 local 版本（不返回 remote）', () {
                final local = createTestTransaction(id: 'local-1', title: '本地版本');
                final remote = createTestTransaction(id: 'local-1', title: '远程版本');

                final resolved = service.resolveConflict(local, remote);

                expect(resolved.id, local.id);
                expect(resolved.title, local.title);
                expect(resolved.title, isNot(remote.title));
            });
        });
    });
}
