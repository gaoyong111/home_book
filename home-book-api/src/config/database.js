/**
 * 数据库配置模块
 * 提供MySQL连接池管理和数据库初始化功能
 */

const mysql = require('mysql2/promise');
require('dotenv').config();

// 数据库连接配置
const dbConfig = {
    host: process.env.DB_HOST,
    port: parseInt(process.env.DB_PORT) || 3306,
    user: process.env.DB_USER,
    password: process.env.DB_PASSWORD,
    database: process.env.DB_NAME,
    waitForConnections: true,
    connectionLimit: 10,
    queueLimit: 0,
    connectTimeout: 10000
};

let pool = null;
let isInitialized = false;

/**
 * 创建数据库连接池
 * @returns {mysql.Pool} 连接池
 */
function createPool() {
    if (!pool) {
        pool = mysql.createPool(dbConfig);
    }
    return pool;
}

/**
 * 测试数据库连接
 * @returns {Promise<boolean>} 连接是否成功
 */
async function testConnection() {
    const testPool = mysql.createPool({
        ...dbConfig,
        connectionLimit: 1
    });

    try {
        const connection = await testPool.getConnection();
        await connection.ping();
        connection.release();
        await testPool.end();
        return true;
    } catch (error) {
        await testPool.end().catch(() => {});
        return false;
    }
}

/**
 * 初始化数据库表结构
 * 创建用户表和交易记录表
 */
async function initDatabase() {
    createPool();

    let connection;
    try {
        connection = await pool.getConnection();

        // 创建用户表
        await connection.execute(`
            CREATE TABLE IF NOT EXISTS users (
                id VARCHAR(36) PRIMARY KEY,
                username VARCHAR(50) NOT NULL UNIQUE,
                password VARCHAR(255) NOT NULL,
                email VARCHAR(100),
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
        `);

        // 创建交易记录表
        await connection.execute(`
            CREATE TABLE IF NOT EXISTS transactions (
                id VARCHAR(36) PRIMARY KEY,
                user_id VARCHAR(36) NOT NULL,
                title VARCHAR(255),
                amount INT UNSIGNED NOT NULL,
                date DATETIME NOT NULL,
                type ENUM('income', 'expense') NOT NULL,
                category VARCHAR(50) NOT NULL,
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
                is_deleted TINYINT(1) DEFAULT 0,
                INDEX idx_user_date (user_id, date),
                INDEX idx_user_updated (user_id, updated_at),
                INDEX idx_type (type),
                FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
        `);

        // 创建分类表（用户自定义分类）
        await connection.execute(`
            CREATE TABLE IF NOT EXISTS categories (
                id INT AUTO_INCREMENT PRIMARY KEY,
                user_id VARCHAR(36) NOT NULL,
                name VARCHAR(50) NOT NULL,
                emoji VARCHAR(10),
                color VARCHAR(20),
                is_expense TINYINT(1) NOT NULL DEFAULT 1,
                created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
                INDEX idx_user_id (user_id),
                UNIQUE KEY uk_user_category (user_id, name, is_expense),
                FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
        `);

        isInitialized = true;
        console.log('✅ 数据库表初始化完成');
    } finally {
        if (connection) {
            connection.release();
        }
    }
}

/**
 * 执行查询
 * @param {string} sql - SQL语句
 * @param {Array} params - 参数数组
 * @returns {Promise<Array>} 查询结果
 */
async function query(sql, params = []) {
    if (!pool) {
        createPool();
    }
    const [rows] = await pool.execute(sql, params);
    return rows;
}

/**
 * 获取连接池实例
 * @returns {mysql.Pool} 连接池
 */
function getPool() {
    if (!pool) {
        createPool();
    }
    return pool;
}

/**
 * 检查数据库是否已初始化
 * @returns {boolean}
 */
function isDbInitialized() {
    return isInitialized;
}

/**
 * 关闭数据库连接池
 */
async function closePool() {
    if (pool) {
        await pool.end();
        pool = null;
        isInitialized = false;
        console.log('📦 数据库连接池已关闭');
    }
}

module.exports = {
    initDatabase,
    testConnection,
    query,
    getPool,
    closePool,
    isDbInitialized,
    createPool
};
