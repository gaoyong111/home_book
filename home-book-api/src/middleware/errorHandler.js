/**
 * 全局错误处理中间件
 */

/**
 * 404处理中间件
 */
function notFoundHandler(req, res, next) {
    res.status(404).json({
        status: 'error',
        message: '请求的资源不存在'
    });
}

/**
 * 全局错误处理中间件
 * 生产环境下隐藏详细错误信息，防止敏感信息泄露
 */
function errorHandler(err, req, res, next) {
    console.error('❌ 服务器错误:', err);

    // 数据库唯一约束冲突
    if (err.code === 'ER_DUP_ENTRY') {
        return res.status(400).json({
            status: 'error',
            message: '数据已存在'
        });
    }

    // 验证错误
    if (err.name === 'ValidationError') {
        return res.status(400).json({
            status: 'error',
            message: err.message
        });
    }

    // 生产环境隐藏详细错误信息
    const isProduction = process.env.NODE_ENV === 'production';

    res.status(err.status || 500).json({
        status: 'error',
        message: isProduction ? '服务器内部错误' : (err.message || '服务器内部错误'),
        ...(isProduction ? {} : { detail: err.stack })
    });
}

module.exports = {
    notFoundHandler,
    errorHandler
};
