# HomeBook API 部署指南

## 项目结构

```
home-book-api/
├── src/
│   ├── app.js              # 应用入口
│   ├── config/
│   │   └── database.js     # 数据库配置
│   ├── middleware/
│   │   ├── auth.js         # JWT认证中间件
│   │   └── errorHandler.js # 错误处理中间件
│   └── routes/
│       ├── auth.js         # 认证路由
│       ├── transactions.js # 交易路由
│       └── categories.js   # 分类路由
├── .env                    # 环境配置（不提交到Git）
├── .env.example            # 环境配置示例
├── package.json
└── README.md
```

## API 接口

### 认证接口

| 接口 | 方法 | 说明 |
|------|------|------|
| `/api/auth/register` | POST | 用户注册 |
| `/api/auth/login` | POST | 用户登录 |
| `/api/auth/me` | GET | 获取当前用户信息 |
| `/api/auth/password` | PUT | 修改密码 |

### 交易接口

| 接口 | 方法 | 说明 |
|------|------|------|
| `/api/transactions` | GET | 获取所有交易记录 |
| `/api/transactions?since={timestamp}` | GET | 增量同步 |
| `/api/transactions/:id` | GET | 获取单条交易 |
| `/api/transactions` | POST | 新增交易 |
| `/api/transactions/:id` | PUT | 更新交易 |
| `/api/transactions/:id` | DELETE | 删除交易 |
| `/api/transactions/sync` | POST | 批量同步 |
| `/api/transactions/deleted` | GET | 获取已删除列表 |

### 分类接口

| 接口 | 方法 | 说明 |
|------|------|------|
| `/api/categories` | GET | 获取所有分类 |
| `/api/categories` | POST | 新增分类 |
| `/api/categories/:id` | PUT | 更新分类 |
| `/api/categories/:id` | DELETE | 删除分类 |

## 本地开发

```bash
# 安装依赖
pnpm install

# 启动开发服务器（热重载）
pnpm dev

# 启动生产服务器
pnpm start
```

## NAS 部署

### 1. 准备工作

确保 NAS 已安装：
- Node.js 18+
- MySQL/MariaDB
- PM2（推荐用于进程管理）

### 2. 上传项目

将 `home-book-api` 文件夹上传到 NAS，例如 `/volume1/docker/home-book-api`

### 3. 配置环境变量

```bash
cd /volume1/docker/home-book-api
cp .env.example .env
```

编辑 `.env` 文件：

```env
# 服务器配置
PORT=41000
HOSTNAME=0.0.0.0
NODE_ENV=production

# 数据库配置（使用NAS内部IP）
DB_HOST=192.168.2.132
DB_PORT=1120
DB_USER=root
DB_PASSWORD=your_password
DB_NAME=home_book_db

# JWT配置
JWT_SECRET=your_random_secret_key_here
JWT_EXPIRES_IN=7d
```

### 4. 安装依赖并启动

```bash
# 安装依赖
pnpm install

# 使用 PM2 启动（推荐）
pm2 start ecosystem.config.js

# 设置开机自启
pm2 save
pm2 startup
```

### 5. 反向代理配置（Nginx）

```nginx
server {
    listen 80;
    server_name api.yourdomain.com;

    location / {
        proxy_pass http://127.0.0.1:41000;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_cache_bypass $http_upgrade;
    }
}
```

### 6. 前端配置

在 Flutter 前端项目中，修改 API 地址：

```dart
// lib/services/api_sync_service.dart
final apiService = ApiSyncService(
    baseUrl: 'https://api.yourdomain.com',  // 或 http://NAS_IP:41000
);
```

## 数据库表结构

项目首次启动时会自动创建以下表：

- `users` - 用户表
- `transactions` - 交易记录表
- `categories` - 分类表

## 常用命令

```bash
# 查看服务状态
pm2 status

# 查看日志
pm2 logs home-book-api

# 重启服务
pm2 restart home-book-api

# 停止服务
pm2 stop home-book-api
```

## 安全建议

1. **修改 JWT_SECRET**：使用随机字符串作为密钥
2. **启用 HTTPS**：配置 SSL 证书
3. **限制数据库访问**：只允许本地连接
4. **定期备份**：设置数据库自动备份
