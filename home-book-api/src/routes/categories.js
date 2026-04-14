/**
 * 分类路由
 * 处理用户自定义分类的CRUD操作
 */

const express = require('express');
const router = express.Router();
const { query } = require('../config/database');
const { authMiddleware } = require('../middleware/auth');

// 所有分类路由都需要认证
router.use(authMiddleware);

/**
 * 获取用户所有分类
 * @route GET /api/categories
 */
router.get('/', async (req, res, next) => {
    try {
        const userId = req.user.userId;
        
        const categories = await query(
            'SELECT id, name, emoji, color, is_expense FROM categories WHERE user_id = ? ORDER BY is_expense, name',
            [userId]
        );
        
        res.json({
            status: 'success',
            categories: categories.map(c => ({
                id: c.id,
                name: c.name,
                emoji: c.emoji,
                color: c.color,
                isExpense: !!c.is_expense
            }))
        });
    } catch (error) {
        next(error);
    }
});

/**
 * 新增分类
 * @route POST /api/categories
 */
router.post('/', async (req, res, next) => {
    try {
        const userId = req.user.userId;
        const { name, emoji, color, isExpense } = req.body;
        
        if (!name) {
            return res.status(400).json({
                status: 'error',
                message: '分类名称不能为空'
            });
        }
        
        await query(
            'INSERT INTO categories (user_id, name, emoji, color, is_expense) VALUES (?, ?, ?, ?, ?)',
            [userId, name, emoji || '📁', color || '#666666', isExpense !== false ? 1 : 0]
        );
        
        res.status(201).json({
            status: 'success',
            message: '创建成功'
        });
    } catch (error) {
        if (error.code === 'ER_DUP_ENTRY') {
            return res.status(400).json({
                status: 'error',
                message: '该分类已存在'
            });
        }
        next(error);
    }
});

/**
 * 删除分类
 * @route DELETE /api/categories/:id
 */
router.delete('/:id', async (req, res, next) => {
    try {
        const userId = req.user.userId;
        const { id } = req.params;
        
        const result = await query(
            'DELETE FROM categories WHERE id = ? AND user_id = ?',
            [id, userId]
        );
        
        if (result.affectedRows === 0) {
            return res.status(404).json({
                status: 'error',
                message: '分类不存在'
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

module.exports = router;
