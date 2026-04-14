import 'dart:convert';
import 'dart:io';

import 'sync_service.dart';
import '../models/transaction.dart';

/// API 同步服务
///
/// 通过 HTTP API 与后端服务器进行数据同步。
/// 支持用户认证、数据推送、数据拉取和冲突解决。
class ApiSyncService implements SyncService {
    /// API 基础地址
    final String baseUrl;

    /// 认证令牌
    String? _token;

    /// 上次同步时间戳（用于增量同步）
    DateTime? _lastSyncAt;

    /// HTTP 客户端
    final HttpClient _httpClient;

    /// 创建 API 同步服务
    ///
    /// @param baseUrl API 基础地址
    /// @param token 认证令牌（可选，登录后设置）
    ApiSyncService({
        required this.baseUrl,
        String? token,
    }) : _token = token, _httpClient = HttpClient();

    /// 设置认证令牌
    set token(String? value) => _token = value;

    /// 获取当前令牌
    String? get token => _token;

    /// 设置上次同步时间
    set lastSyncAt(DateTime? value) => _lastSyncAt = value;

    /// 获取上次同步时间
    DateTime? get lastSyncAt => _lastSyncAt;

    // ==================== 认证相关 ====================

    /// 用户登录
    ///
    /// @param username 用户名
    /// @param password 密码
    /// @returns 登录成功返回 true
    Future<bool> login(String username, String password) async {
        try {
            final response = await _post('/api/auth/login', {
                'username': username,
                'password': password,
            });

            if (response['status'] == 'success') {
                _token = response['data']['token'];
                return true;
            }
            return false;
        } catch (e) {
            rethrow;
        }
    }

    /// 用户注册
    ///
    /// @param username 用户名
    /// @param password 密码
    /// @param email 邮箱（可选）
    /// @returns 注册成功返回 true
    Future<bool> register(String username, String password, {String? email}) async {
        try {
            final body = <String, dynamic>{
                'username': username,
                'password': password,
            };
            if (email != null) {
                body['email'] = email;
            }

            final response = await _post('/api/auth/register', body);

            if (response['status'] == 'success') {
                _token = response['data']['token'];
                return true;
            }
            return false;
        } catch (e) {
            rethrow;
        }
    }

    /// 修改密码
    ///
    /// @param oldPassword 旧密码
    /// @param newPassword 新密码
    /// @returns 修改成功返回 true
    Future<bool> changePassword(String oldPassword, String newPassword) async {
        try {
            final response = await _put('/api/auth/password', {
                'oldPassword': oldPassword,
                'newPassword': newPassword,
            });
            return response['status'] == 'success';
        } catch (e) {
            rethrow;
        }
    }

    // ==================== SyncService 接口实现 ====================

    @override
    Future<SyncResult> push(List<Transaction> transactions) async {
        if (_token == null) {
            return SyncResult(
                status: SyncStatus.error,
                message: '未登录，请先登录',
            );
        }

        try {
            final response = await _post('/api/transactions/sync', {
                'transactions': transactions.map((t) => _transactionToJson(t)).toList(),
            });

            final status = response['status'] as String;
            final syncStatus = status == 'conflict'
                ? SyncStatus.conflict
                : status == 'success'
                    ? SyncStatus.success
                    : SyncStatus.error;

            // 更新同步时间
            if (response['syncedAt'] != null) {
                _lastSyncAt = DateTime.parse(response['syncedAt'] as String);
            }

            return SyncResult(
                status: syncStatus,
                message: response['message'] as String?,
                syncedAt: _lastSyncAt ?? DateTime.now(),
            );
        } catch (e) {
            return SyncResult(
                status: SyncStatus.error,
                message: '同步失败: $e',
            );
        }
    }

    @override
    Future<SyncResult> pull() async {
        if (_token == null) {
            return SyncResult(
                status: SyncStatus.error,
                message: '未登录，请先登录',
            );
        }

        try {
            // 构建增量同步URL
            String url = '/api/transactions';
            if (_lastSyncAt != null) {
                url += '?since=${_lastSyncAt!.toUtc().toIso8601String()}';
            }

            final response = await _get(url);

            if (response['status'] == 'success') {
                // 适配新的统一响应格式 data.transactions
                final data = response['data'] as Map<String, dynamic>?;
                final rawList = data != null
                    ? data['transactions'] as List
                    : response['transactions'] as List;

                final transactions = rawList
                    .map((json) => _transactionFromJson(json as Map<String, dynamic>))
                    .toList();

                // 更新最后同步时间
                final syncedAtStr = data?['syncedAt'] ?? response['syncedAt'];
                if (syncedAtStr != null) {
                    _lastSyncAt = DateTime.parse(syncedAtStr as String);
                }

                return SyncResult(
                    status: SyncStatus.success,
                    message: response['message'] as String?,
                    transactions: transactions,
                    syncedAt: _lastSyncAt ?? DateTime.now(),
                );
            }

            return SyncResult(
                status: SyncStatus.error,
                message: response['message'] as String?,
            );
        } catch (e) {
            return SyncResult(
                status: SyncStatus.error,
                message: '拉取失败: $e',
            );
        }
    }

    @override
    Transaction resolveConflict(Transaction local, Transaction remote) {
        // 策略：保留更新时间较新的版本
        // 由于 Transaction 模型没有 updatedAt，这里默认保留本地版本
        // TODO: Transaction 模型添加 updatedAt 后，按时间戳比较
        return local;
    }

    // ==================== 已删除记录同步 ====================

    /// 获取服务器端已删除的交易ID列表
    ///
    /// 用于本地同步时删除对应的本地记录
    /// @param since 增量同步起始时间（可选）
    /// @returns 已删除的交易ID列表
    Future<List<DeletedTransaction>> pullDeleted({DateTime? since}) async {
        if (_token == null) {
            return [];
        }

        try {
            String url = '/api/transactions/deleted';
            if (since != null) {
                url += '?since=${since.toUtc().toIso8601String()}';
            }

            final response = await _get(url);

            if (response['status'] == 'success') {
                final data = response['data'] as Map<String, dynamic>?;
                final deletedList = data != null
                    ? data['deleted'] as List
                    : response['deleted'] as List;

                return deletedList.map((json) {
                    final map = json as Map<String, dynamic>;
                    return DeletedTransaction(
                        id: map['id'] as String,
                        deletedAt: DateTime.parse(map['deletedAt'] as String),
                    );
                }).toList();
            }
            return [];
        } catch (e) {
            return [];
        }
    }

    // ==================== 分类同步 ====================

    /// 获取服务器端用户自定义分类
    ///
    /// @returns 分类列表
    Future<List<RemoteCategory>> pullCategories() async {
        if (_token == null) {
            return [];
        }

        try {
            final response = await _get('/api/categories');

            if (response['status'] == 'success') {
                final categories = response['categories'] as List;
                return categories.map((json) {
                    final map = json as Map<String, dynamic>;
                    return RemoteCategory(
                        id: map['id'],
                        name: map['name'] as String,
                        emoji: map['emoji'] as String?,
                        color: map['color'] as String?,
                        isExpense: map['isExpense'] as bool? ?? true,
                    );
                }).toList();
            }
            return [];
        } catch (e) {
            return [];
        }
    }

    /// 推送自定义分类到服务器
    ///
    /// @param name 分类名称
    /// @param emoji emoji图标
    /// @param color 颜色
    /// @param isExpense 是否为支出分类
    /// @returns 创建成功返回 true
    Future<bool> pushCategory({
        required String name,
        String? emoji,
        String? color,
        bool isExpense = true,
    }) async {
        if (_token == null) {
            return false;
        }

        try {
            final response = await _post('/api/categories', {
                'name': name,
                'emoji': emoji ?? '📁',
                'color': color ?? '#666666',
                'isExpense': isExpense,
            });
            return response['status'] == 'success';
        } catch (e) {
            return false;
        }
    }

    // ==================== HTTP 工具方法 ====================

    /// 发送 GET 请求
    Future<Map<String, dynamic>> _get(String path) async {
        final uri = Uri.parse('$baseUrl$path');
        final request = await _httpClient.getUrl(uri);

        _addHeaders(request);

        final response = await request.close();
        final body = await response.transform(utf8.decoder).join();

        if (response.statusCode != 200) {
            throw Exception('HTTP ${response.statusCode}: $body');
        }

        return json.decode(body) as Map<String, dynamic>;
    }

    /// 发送 POST 请求
    Future<Map<String, dynamic>> _post(String path, Map<String, dynamic> body) async {
        final uri = Uri.parse('$baseUrl$path');
        final request = await _httpClient.postUrl(uri);

        _addHeaders(request);
        request.headers.contentType = ContentType.json;
        request.write(json.encode(body));

        final response = await request.close();
        final responseBody = await response.transform(utf8.decoder).join();

        if (response.statusCode != 200 && response.statusCode != 201) {
            throw Exception('HTTP ${response.statusCode}: $responseBody');
        }

        return json.decode(responseBody) as Map<String, dynamic>;
    }

    /// 发送 PUT 请求
    Future<Map<String, dynamic>> _put(String path, Map<String, dynamic> body) async {
        final uri = Uri.parse('$baseUrl$path');
        final request = await _httpClient.putUrl(uri);

        _addHeaders(request);
        request.headers.contentType = ContentType.json;
        request.write(json.encode(body));

        final response = await request.close();
        final responseBody = await response.transform(utf8.decoder).join();

        if (response.statusCode != 200 && response.statusCode != 201) {
            throw Exception('HTTP ${response.statusCode}: $responseBody');
        }

        return json.decode(responseBody) as Map<String, dynamic>;
    }

    /// 添加请求头
    void _addHeaders(HttpClientRequest request) {
        request.headers.set('Content-Type', 'application/json');
        request.headers.set('Accept', 'application/json');

        if (_token != null) {
            request.headers.set('Authorization', 'Bearer $_token');
        }
    }

    /// 将 Transaction 转换为 JSON
    Map<String, dynamic> _transactionToJson(Transaction t) {
        return {
            'id': t.id,
            'title': t.title,
            'amount': t.amount,
            'date': t.date.toUtc().toIso8601String(),
            'type': t.type == TransactionType.income ? 'income' : 'expense',
            'category': t.category,
            // 传递 updatedAt 用于服务端冲突检测
            // 如果 Transaction 模型没有此字段，默认使用当前时间
            'updatedAt': DateTime.now().toUtc().toIso8601String(),
        };
    }

    /// 从 JSON 创建 Transaction
    Transaction _transactionFromJson(Map<String, dynamic> json) {
        return Transaction(
            id: json['id'] as String,
            title: json['title'] as String? ?? '',
            amount: json['amount'] as int,
            date: DateTime.parse(json['date'] as String),
            type: json['type'] == 'income' ? TransactionType.income : TransactionType.expense,
            category: json['category'] as String,
        );
    }

    /// 关闭 HTTP 客户端
    void dispose() {
        _httpClient.close();
    }
}

/// 已删除的交易记录
class DeletedTransaction {
    /// 交易ID
    final String id;

    /// 删除时间
    final DateTime deletedAt;

    DeletedTransaction({
        required this.id,
        required this.deletedAt,
    });
}

/// 远程分类数据
class RemoteCategory {
    /// 分类ID
    final dynamic id;

    /// 分类名称
    final String name;

    /// emoji图标
    final String? emoji;

    /// 显示颜色
    final String? color;

    /// 是否为支出分类
    final bool isExpense;

    RemoteCategory({
        required this.id,
        required this.name,
        this.emoji,
        this.color,
        required this.isExpense,
    });
}
