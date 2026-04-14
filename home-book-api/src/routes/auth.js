/**
 * 用户认证路由
 * 处理用户注册、登录等认证相关请求
 */

const express = require('express');
const router = express.Router();
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const { v4: uuidv4 } = require('uuid');
const { query } = require('../config/database');
const { authMiddleware } = require('../middleware/auth');

/**
 * 用户注册
 * @route POST /api/auth/register
 * @param {string} username - 用户名
 * @param {string} password - 密码
 * @param {string} email - 邮箱（可选）
 */
router.post('/register', async (req, res, next) => {
    try {
        const { username, password, email } = req.body;

        // 参数验证
        if (!username || !password) {
            return res.status(400).json({
                status: 'error',
                message: '用户名和密码不能为空'
            });
        }

        if (username.length < 3 || username.length > 50) {
            return res.status(400).json({
                status: 'error',
                message: '用户名长度需在3-50个字符之间'
            });
        }

        if (password.length < 6) {
            return res.status(400).json({
                status: 'error',
                message: '密码长度至少6个字符'
            });
        }

        // 密码复杂度校验：至少包含字母和数字
        if (!/[a-zA-Z]/.test(password) || !/[0-9]/.test(password)) {
            return res.status(400).json({
                status: 'error',
                message: '密码必须同时包含字母和数字'
            });
        }

        // 检查用户名是否已存在
        const existingUsers = await query(
            'SELECT id FROM users WHERE username = ?',
            [username]
        );

        if (existingUsers.length > 0) {
            return res.status(400).json({
                status: 'error',
                message: '用户名已存在'
            });
        }

        // 加密密码
        const hashedPassword = await bcrypt.hash(password, 10);

        // 创建用户
        const userId = uuidv4();
        await query(
            'INSERT INTO users (id, username, password, email) VALUES (?, ?, ?, ?)',
            [userId, username, hashedPassword, email || null]
        );

        // 生成token
        const token = jwt.sign(
            { userId, username },
            process.env.JWT_SECRET,
            { expiresIn: process.env.JWT_EXPIRES_IN }
        );

        res.status(201).json({
            status: 'success',
            message: '注册成功',
            data: {
                user: {
                    id: userId,
                    username,
                    email: email || null
                },
                token
            }
        });
    } catch (error) {
        next(error);
    }
});

/**
 * 用户登录
 * @route POST /api/auth/login
 * @param {string} username - 用户名
 * @param {string} password - 密码
 */
router.post('/login', async (req, res, next) => {
    try {
        const { username, password } = req.body;

        // 参数验证
        if (!username || !password) {
            return res.status(400).json({
                status: 'error',
                message: '用户名和密码不能为空'
            });
        }

        // 查询用户
        const users = await query(
            'SELECT id, username, password, email FROM users WHERE username = ?',
            [username]
        );

        if (users.length === 0) {
            return res.status(401).json({
                status: 'error',
                message: '用户名或密码错误'
            });
        }

        const user = users[0];

        // 验证密码
        const isValidPassword = await bcrypt.compare(password, user.password);

        if (!isValidPassword) {
            return res.status(401).json({
                status: 'error',
                message: '用户名或密码错误'
            });
        }

        // 生成token
        const token = jwt.sign(
            { userId: user.id, username: user.username },
            process.env.JWT_SECRET,
            { expiresIn: process.env.JWT_EXPIRES_IN }
        );

        res.json({
            status: 'success',
            message: '登录成功',
            data: {
                user: {
                    id: user.id,
                    username: user.username,
                    email: user.email
                },
                token
            }
        });
    } catch (error) {
        next(error);
    }
});

/**
 * 获取当前用户信息
 * @route GET /api/auth/me
 */
router.get('/me', authMiddleware, async (req, res, next) => {
    try {
        const users = await query(
            'SELECT id, username, email, created_at FROM users WHERE id = ?',
            [req.user.userId]
        );

        if (users.length === 0) {
            return res.status(404).json({
                status: 'error',
                message: '用户不存在'
            });
        }

        res.json({
            status: 'success',
            data: {
                user: users[0]
            }
        });
    } catch (error) {
        next(error);
    }
});

/**
 * 修改密码
 * @route PUT /api/auth/password
 */
router.put('/password', authMiddleware, async (req, res, next) => {
    try {
        const { oldPassword, newPassword } = req.body;

        if (!oldPassword || !newPassword) {
            return res.status(400).json({
                status: 'error',
                message: '旧密码和新密码不能为空'
            });
        }

        if (newPassword.length < 6) {
            return res.status(400).json({
                status: 'error',
                message: '新密码长度至少6个字符'
            });
        }

        if (!/[a-zA-Z]/.test(newPassword) || !/[0-9]/.test(newPassword)) {
            return res.status(400).json({
                status: 'error',
                message: '新密码必须同时包含字母和数字'
            });
        }

        // 查询当前密码
        const users = await query(
            'SELECT password FROM users WHERE id = ?',
            [req.user.userId]
        );

        if (users.length === 0) {
            return res.status(404).json({
                status: 'error',
                message: '用户不存在'
            });
        }

        // 验证旧密码
        const isValid = await bcrypt.compare(oldPassword, users[0].password);
        if (!isValid) {
            return res.status(401).json({
                status: 'error',
                message: '旧密码错误'
            });
        }

        // 更新密码
        const hashedPassword = await bcrypt.hash(newPassword, 10);
        await query(
            'UPDATE users SET password = ? WHERE id = ?',
            [hashedPassword, req.user.userId]
        );

        res.json({
            status: 'success',
            message: '密码修改成功'
        });
    } catch (error) {
        next(error);
    }
});

module.exports = router;
