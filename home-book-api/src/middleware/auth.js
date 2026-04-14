/**
 * JWT认证中间件
 * 验证请求头中的Bearer Token
 */

const jwt = require('jsonwebtoken');

/**
 * 认证中间件
 * 验证JWT token并注入用户信息到req对象
 */
function authMiddleware(req, res, next) {
    const authHeader = req.headers.authorization;
    
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
        return res.status(401).json({
            status: 'error',
            message: '未提供认证令牌'
        });
    }
    
    const token = authHeader.split(' ')[1];
    
    try {
        const decoded = jwt.verify(token, process.env.JWT_SECRET);
        req.user = decoded;
        next();
    } catch (error) {
        if (error.name === 'TokenExpiredError') {
            return res.status(401).json({
                status: 'error',
                message: '令牌已过期'
            });
        }
        return res.status(401).json({
            status: 'error',
            message: '无效的令牌'
        });
    }
}

/**
 * 可选认证中间件
 * 如果有token则验证，没有也放行
 */
function optionalAuth(req, res, next) {
    const authHeader = req.headers.authorization;
    
    if (authHeader && authHeader.startsWith('Bearer ')) {
        const token = authHeader.split(' ')[1];
        try {
            const decoded = jwt.verify(token, process.env.JWT_SECRET);
            req.user = decoded;
        } catch (error) {
            // 忽略错误，继续执行
        }
    }
    next();
}

module.exports = {
    authMiddleware,
    optionalAuth
};
