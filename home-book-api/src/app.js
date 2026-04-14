/**
 * HomeBook API 服务入口
 * 记账应用后端服务
 */

require('dotenv').config();

const express = require('express');
const cors = require('cors');
const { initDatabase, closePool, testConnection, isDbInitialized } = require('./config/database');
const { notFoundHandler, errorHandler } = require('./middleware/errorHandler');

// 路由导入
const authRoutes = require('./routes/auth');
const transactionRoutes = require('./routes/transactions');
const categoryRoutes = require('./routes/categories');

const app = express();
const PORT = process.env.PORT || 41000;

// CORS 配置：从环境变量读取允许的域名
const corsOrigins = process.env.CORS_ORIGINS
    ? process.env.CORS_ORIGINS.split(',').map(s => s.trim())
    : '*';

app.use(cors({
    origin: corsOrigins,
    methods: ['GET', 'POST', 'PUT', 'DELETE', 'OPTIONS'],
    allowedHeaders: ['Content-Type', 'Authorization']
}));

app.use(express.json({ limit: '10mb' }));

// 请求日志
app.use((req, res, next) => {
    console.log(`📥 ${new Date().toISOString()} ${req.method} ${req.path}`);
    next();
});

// 数据库状态检查中间件
app.use(async (req, res, next) => {
    // 跳过健康检查和静态路由
    if (req.path === '/health' || req.path === '/api' || req.path === '/') {
        return next();
    }

    // 如果数据库未初始化，尝试初始化
    if (!isDbInitialized()) {
        try {
            await initDatabase();
        } catch (error) {
            console.error('❌ 数据库初始化失败:', error.message);
            return res.status(503).json({
                status: 'error',
                message: '数据库连接失败，请检查数据库配置',
                error: process.env.NODE_ENV === 'development' ? error.message : undefined
            });
        }
    }

    next();
});

// API路由
app.use('/api/auth', authRoutes);
app.use('/api/transactions', transactionRoutes);
app.use('/api/categories', categoryRoutes);

// 健康检查
app.get('/health', async (req, res) => {
    let dbConnected = false;
    try {
        dbConnected = await testConnection();
    } catch (e) {
        // 健康检查永远不抛异常
    }

    res.json({
        status: 'ok',
        timestamp: new Date().toISOString(),
        version: '1.0.0',
        database: dbConnected ? 'connected' : 'disconnected'
    });
});

// API根路径
app.get('/api', (req, res) => {
    res.json({
        name: 'HomeBook API',
        version: '1.0.0',
        description: '记账应用后端服务',
        endpoints: {
            auth: {
                'POST /api/auth/register': '用户注册',
                'POST /api/auth/login': '用户登录',
                'GET /api/auth/me': '获取当前用户信息',
                'PUT /api/auth/password': '修改密码'
            },
            transactions: {
                'GET /api/transactions': '获取所有交易记录（支持分页）',
                'GET /api/transactions?since={timestamp}': '增量同步',
                'GET /api/transactions/:id': '获取单条交易',
                'POST /api/transactions': '新增交易',
                'PUT /api/transactions/:id': '更新交易',
                'DELETE /api/transactions/:id': '删除交易',
                'POST /api/transactions/sync': '批量同步',
                'GET /api/transactions/deleted': '获取已删除列表'
            },
            categories: {
                'GET /api/categories': '获取所有分类',
                'POST /api/categories': '新增分类',
                'PUT /api/categories/:id': '更新分类',
                'DELETE /api/categories/:id': '删除分类'
            }
        }
    });
});

// 错误处理
app.use(notFoundHandler);
app.use(errorHandler);

// 保存 server 实例用于优雅关闭
let server = null;

// 启动服务器
async function startServer() {
    // JWT Secret 安全检查
    if (process.env.NODE_ENV === 'production' &&
        process.env.JWT_SECRET === 'home_book_jwt_secret_key_2024') {
        console.error('❌ 安全警告：生产环境请修改 .env 中的 JWT_SECRET');
        process.exit(1);
    }

    try {
        // 尝试初始化数据库（不阻塞启动）
        console.log('🔄 正在连接数据库...');
        const dbConnected = await testConnection();

        if (dbConnected) {
            await initDatabase();
        } else {
            console.log('⚠️  数据库连接失败，服务将以延迟初始化模式启动');
            console.log('   数据库将在首次API请求时尝试连接');
        }

        // 启动HTTP服务
        server = app.listen(PORT, () => {
            console.log(`\n🚀 HomeBook API 服务已启动`);
            console.log(`📍 地址: http://${process.env.HOSTNAME || 'localhost'}:${PORT}`);
            console.log(`📖 API文档: http://${process.env.HOSTNAME || 'localhost'}:${PORT}/api`);
            console.log(`💚 健康检查: http://${process.env.HOSTNAME || 'localhost'}:${PORT}/health\n`);
        });
    } catch (error) {
        console.error('❌ 启动失败:', error.message);
        process.exit(1);
    }
}

/**
 * 优雅关闭服务器
 * 关闭HTTP server和数据库连接池
 */
async function gracefulShutdown(signal) {
    console.log(`\n🔄 收到 ${signal}，正在关闭服务器...`);

    if (server) {
        // 停止接收新请求
        server.close(() => {
            console.log('📦 HTTP服务器已关闭');
        });
    }

    // 关闭数据库连接池
    await closePool();
    process.exit(0);
}

process.on('SIGINT', () => gracefulShutdown('SIGINT'));
process.on('SIGTERM', () => gracefulShutdown('SIGTERM'));

startServer();
