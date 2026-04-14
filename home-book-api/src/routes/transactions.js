/**
 * 交易记录路由
 * 处理交易数据的CRUD和同步操作
 */

const express = require('express');
const router = express.Router();
const { v4: uuidv4 } = require('uuid');
const { query } = require('../config/database');
const { authMiddleware } = require('../middleware/auth');

// 所有交易路由都需要认证
router.use(authMiddleware);

/**
 * 验证日期字符串是否有效
 * @param {string} dateStr - 日期字符串
 * @returns {boolean} 是否有效
 */
function isValidDate(dateStr) {
    const d = new Date(dateStr);
    return !isNaN(d.getTime());
}

/**
 * 获取所有交易记录
 * @route GET /api/transactions
 * @query {string} since - 增量同步时间戳（可选）
 * @query {number} page - 页码（可选，默认1）
 * @query {number} pageSize - 每页数量（可选，默认100，最大500）
 */
router.get('/', async (req, res, next) => {
    try {
        const userId = req.user.userId;
        const since = req.query.since;
        const page = Math.max(1, parseInt(req.query.page) || 1);
        const pageSize = Math.min(500, Math.max(1, parseInt(req.query.pageSize) || 100));
        const offset = (page - 1) * pageSize;

        let sql = 'SELECT * FROM transactions WHERE user_id = ? AND is_deleted = 0';
        const countSql = 'SELECT COUNT(*) as total FROM transactions WHERE user_id = ? AND is_deleted = 0';
        const params = [userId];

        // 增量同步：获取指定时间后的变更
        if (since) {
            if (!isValidDate(since)) {
                return res.status(400).json({
                    status: 'error',
                    message: '无效的同步时间戳'
                });
            }
            sql += ' AND updated_at > ?';
            params.push(new Date(since));
        }

        // 查询总数
        const countResult = await query(countSql, [userId]);
        const total = countResult[0].total;

        sql += ' ORDER BY date DESC, created_at DESC LIMIT ? OFFSET ?';
        params.push(pageSize, offset);

        const transactions = await query(sql, params);

        // 格式化返回数据
        const formattedTransactions = transactions.map(t => ({
            id: t.id,
            title: t.title,
            amount: t.amount,
            date: t.date.toISOString(),
            type: t.type,
            category: t.category,
            updatedAt: t.updated_at.toISOString()
        }));

        res.json({
            status: 'success',
            message: '获取成功',
            data: {
                transactions: formattedTransactions,
                syncedAt: new Date().toISOString(),
                pagination: {
                    page,
                    pageSize,
                    total,
                    totalPages: Math.ceil(total / pageSize)
                }
            }
        });
    } catch (error) {
        next(error);
    }
});

/**
 * 获取单条交易记录
 * @route GET /api/transactions/:id
 */
router.get('/:id', async (req, res, next) => {
    try {
        const userId = req.user.userId;
        const { id } = req.params;

        const transactions = await query(
            'SELECT * FROM transactions WHERE id = ? AND user_id = ? AND is_deleted = 0',
            [id, userId]
        );

        if (transactions.length === 0) {
            return res.status(404).json({
                status: 'error',
                message: '交易记录不存在'
            });
        }

        const t = transactions[0];
        res.json({
            status: 'success',
            data: {
                id: t.id,
                title: t.title,
                amount: t.amount,
                date: t.date.toISOString(),
                type: t.type,
                category: t.category,
                updatedAt: t.updated_at.toISOString()
            }
        });
    } catch (error) {
        next(error);
    }
});

/**
 * 新增交易记录
 * @route POST /api/transactions
 */
router.post('/', async (req, res, next) => {
    try {
        const userId = req.user.userId;
        const { id, title, amount, date, type, category } = req.body;

        // 参数验证
        if (amount === undefined || amount === null) {
            return res.status(400).json({
                status: 'error',
                message: '金额不能为空'
            });
        }

        if (typeof amount !== 'number' || amount <= 0) {
            return res.status(400).json({
                status: 'error',
                message: '金额必须为正数'
            });
        }

        if (!type || !['income', 'expense'].includes(type)) {
            return res.status(400).json({
                status: 'error',
                message: '类型必须是 income 或 expense'
            });
        }

        if (!category) {
            return res.status(400).json({
                status: 'error',
                message: '分类不能为空'
            });
        }

        // 日期验证
        const dateObj = date ? new Date(date) : new Date();
        if (isNaN(dateObj.getTime())) {
            return res.status(400).json({
                status: 'error',
                message: '无效的日期格式'
            });
        }

        // 使用客户端提供的ID或生成新ID
        const transactionId = id || uuidv4();

        await query(
            `INSERT INTO transactions (id, user_id, title, amount, date, type, category)
             VALUES (?, ?, ?, ?, ?, ?, ?)`,
            [
                transactionId,
                userId,
                title || '',
                amount,
                dateObj,
                type,
                category
            ]
        );

        res.status(201).json({
            status: 'success',
            message: '创建成功',
            data: {
                id: transactionId,
                title: title || '',
                amount,
                date: dateObj.toISOString(),
                type,
                category
            }
        });
    } catch (error) {
        next(error);
    }
});

/**
 * 更新交易记录
 * @route PUT /api/transactions/:id
 */
router.put('/:id', async (req, res, next) => {
    try {
        const userId = req.user.userId;
        const { id } = req.params;
        const { title, amount, date, type, category } = req.body;

        // 检查记录是否存在
        const existing = await query(
            'SELECT id FROM transactions WHERE id = ? AND user_id = ? AND is_deleted = 0',
            [id, userId]
        );

        if (existing.length === 0) {
            return res.status(404).json({
                status: 'error',
                message: '交易记录不存在'
            });
        }

        // 构建更新语句
        const updates = [];
        const params = [];

        if (title !== undefined) {
            updates.push('title = ?');
            params.push(title);
        }
        if (amount !== undefined) {
            if (typeof amount !== 'number' || amount <= 0) {
                return res.status(400).json({
                    status: 'error',
                    message: '金额必须为正数'
                });
            }
            updates.push('amount = ?');
            params.push(amount);
        }
        if (date !== undefined) {
            const dateObj = new Date(date);
            if (isNaN(dateObj.getTime())) {
                return res.status(400).json({
                    status: 'error',
                    message: '无效的日期格式'
                });
            }
            updates.push('date = ?');
            params.push(dateObj);
        }
        if (type !== undefined) {
            if (!['income', 'expense'].includes(type)) {
                return res.status(400).json({
                    status: 'error',
                    message: '类型必须是 income 或 expense'
                });
            }
            updates.push('type = ?');
            params.push(type);
        }
        if (category !== undefined) {
            updates.push('category = ?');
            params.push(category);
        }

        if (updates.length === 0) {
            return res.status(400).json({
                status: 'error',
                message: '没有要更新的字段'
            });
        }

        params.push(id, userId);

        await query(
            `UPDATE transactions SET ${updates.join(', ')} WHERE id = ? AND user_id = ?`,
            params
        );

        res.json({
            status: 'success',
            message: '更新成功'
        });
    } catch (error) {
        next(error);
    }
});

/**
 * 删除交易记录（软删除）
 * @route DELETE /api/transactions/:id
 */
router.delete('/:id', async (req, res, next) => {
    try {
        const userId = req.user.userId;
        const { id } = req.params;

        // 软删除
        const result = await query(
            'UPDATE transactions SET is_deleted = 1 WHERE id = ? AND user_id = ?',
            [id, userId]
        );

        if (result.affectedRows === 0) {
            return res.status(404).json({
                status: 'error',
                message: '交易记录不存在'
            });
        }

        res.json({
            status: 'success',
            message: '删除成功'
        });
    } catch (error) {
        next(error);
    }
});

/**
 * 批量同步交易数据
 * @route POST /api/transactions/sync
 * @body {Array} transactions - 要同步的交易数组
 */
router.post('/sync', async (req, res, next) => {
    try {
        const userId = req.user.userId;
        const { transactions } = req.body;

        if (!Array.isArray(transactions)) {
            return res.status(400).json({
                status: 'error',
                message: 'transactions 必须是数组'
            });
        }

        if (transactions.length > 500) {
            return res.status(400).json({
                status: 'error',
                message: '单次同步不能超过500条'
            });
        }

        const conflicts = [];
        const failedIds = [];
        const successIds = [];

        for (const t of transactions) {
            try {
                // 基础字段验证
                if (!t.id || !t.type || !t.category || t.amount === undefined) {
                    failedIds.push({ id: t.id || 'unknown', reason: '缺少必要字段' });
                    continue;
                }

                if (!['income', 'expense'].includes(t.type)) {
                    failedIds.push({ id: t.id, reason: '无效的类型' });
                    continue;
                }

                // 日期验证
                const dateObj = new Date(t.date);
                if (isNaN(dateObj.getTime())) {
                    failedIds.push({ id: t.id, reason: '无效的日期' });
                    continue;
                }

                // 检查是否已存在
                const existing = await query(
                    'SELECT id, updated_at FROM transactions WHERE id = ? AND user_id = ?',
                    [t.id, userId]
                );

                if (existing.length > 0) {
                    // 已存在，检查更新时间
                    const serverUpdatedAt = existing[0].updated_at;
                    const clientUpdatedAt = t.updatedAt ? new Date(t.updatedAt) : new Date(0);

                    if (serverUpdatedAt > clientUpdatedAt) {
                        // 服务器版本更新，记录冲突
                        conflicts.push({
                            id: t.id,
                            reason: 'server_newer',
                            serverUpdatedAt: serverUpdatedAt.toISOString()
                        });
                        continue;
                    }

                    // 更新记录
                    await query(
                        `UPDATE transactions SET title = ?, amount = ?, date = ?, type = ?, category = ?, is_deleted = 0
                         WHERE id = ? AND user_id = ?`,
                        [t.title || '', t.amount, dateObj, t.type, t.category, t.id, userId]
                    );
                } else {
                    // 新增记录
                    await query(
                        `INSERT INTO transactions (id, user_id, title, amount, date, type, category)
                         VALUES (?, ?, ?, ?, ?, ?, ?)`,
                        [t.id, userId, t.title || '', t.amount, dateObj, t.type, t.category]
                    );
                }

                successIds.push(t.id);
            } catch (err) {
                console.error(`同步交易 ${t.id} 失败:`, err.message);
                failedIds.push({ id: t.id || 'unknown', reason: err.message });
            }
        }

        const hasConflicts = conflicts.length > 0;

        res.json({
            status: hasConflicts ? 'conflict' : 'success',
            message: hasConflicts ? '同步完成，存在冲突' : '同步成功',
            syncedAt: new Date().toISOString(),
            data: {
                syncedCount: successIds.length,
                conflicts,
                failed: failedIds
            }
        });
    } catch (error) {
        next(error);
    }
});

/**
 * 获取已删除的交易ID列表
 * @route GET /api/transactions/deleted
 */
router.get('/deleted', async (req, res, next) => {
    try {
        const userId = req.user.userId;
        const since = req.query.since;

        let sql = 'SELECT id, updated_at FROM transactions WHERE user_id = ? AND is_deleted = 1';
        const params = [userId];

        if (since) {
            if (!isValidDate(since)) {
                return res.status(400).json({
                    status: 'error',
                    message: '无效的同步时间戳'
                });
            }
            sql += ' AND updated_at > ?';
            params.push(new Date(since));
        }

        const deleted = await query(sql, params);

        res.json({
            status: 'success',
            data: {
                deleted: deleted.map(d => ({
                    id: d.id,
                    deletedAt: d.updated_at.toISOString()
                }))
            }
        });
    } catch (error) {
        next(error);
    }
});

module.exports = router;
