# API 配置说明

## 📋 配置方式

前端 API 配置通过环境变量 `VITE_API_BASE_URL` 来控制。

### 1. 开发环境配置（推荐）

**使用 Vite 代理**（默认方式，已配置好）

在 `frontend-react` 目录下创建 `.env.development` 文件：

```bash
# .env.development
VITE_API_BASE_URL=/api/v1
```

**工作原理：**
- 前端请求 `/api/v1/...` 
- Vite 开发服务器自动代理到 `http://localhost:5001/api/v1/...`
- 避免了 CORS 跨域问题
- 配置在 `vite.config.js` 中：

```javascript
proxy: {
  '/api': {
    target: 'http://localhost:5001',  // 使用5001端口避免macOS AirPlay占用5000端口
    changeOrigin: true
  }
}
```

### 2. 生产环境配置

部署时创建 `.env.production` 文件：

```bash
# .env.production
VITE_API_BASE_URL=https://your-backend-domain.com/api/v1
```

### 3. 直接指定后端地址（不推荐）

如果不想使用代理，可以直接指定完整地址：

```bash
# .env.development
VITE_API_BASE_URL=http://localhost:5001/api/v1
```

⚠️ **注意：** 直接指定地址可能导致 CORS 错误，需要后端正确配置 CORS。

## 🔧 如何修改配置

### 方法1：创建环境变量文件

```bash
cd frontend-react

# 开发环境
echo "VITE_API_BASE_URL=/api/v1" > .env.development

# 生产环境
echo "VITE_API_BASE_URL=https://api.example.com/api/v1" > .env.production
```

### 方法2：修改 vite.config.js

如果要修改代理目标地址，编辑 `vite.config.js`：

```javascript
export default defineConfig({
  plugins: [react()],
  server: {
    port: 3000,
    proxy: {
      '/api': {
        target: 'http://localhost:5001',  // 改为你的后端地址（默认5001避免macOS AirPlay冲突）
        changeOrigin: true,
        // 可选：修改路径
        // rewrite: (path) => path.replace(/^\/api/, '')
      }
    }
  }
})
```

## 📝 配置示例

### 示例1：本地开发（默认）

```bash
# .env.development
VITE_API_BASE_URL=/api/v1
```

后端运行在 `http://localhost:5001`，前端运行在 `http://localhost:3000`

### 示例2：后端在不同端口

如果后端运行在 `http://localhost:8000`：

```javascript
// vite.config.js
proxy: {
  '/api': {
    target: 'http://localhost:8000',  // 修改这里
    changeOrigin: true
  }
}
```

### 示例3：后端在不同主机

如果后端运行在 `http://192.168.1.100:5000`：

```javascript
// vite.config.js
proxy: {
  '/api': {
    target: 'http://192.168.1.100:5000',
    changeOrigin: true
  }
}
```

或者直接设置环境变量：

```bash
# .env.development
VITE_API_BASE_URL=http://192.168.1.100:5000/api/v1
```

### 示例4：生产环境部署

```bash
# .env.production
VITE_API_BASE_URL=https://api.cuhk-sz.edu.cn/api/v1
```

## 🔍 验证配置

配置完成后，重启开发服务器：

```bash
npm run dev
```

检查浏览器控制台 Network 面板，确认：
- 请求 URL 是否为预期地址
- 响应状态码是否正常
- 没有 CORS 错误

## 🐛 常见问题

### Q1: 修改配置后不生效？

**原因：** 环境变量只在启动时加载

**解决：** 重启开发服务器

```bash
# 停止当前服务器 (Ctrl+C)
# 重新启动
npm run dev
```

### Q2: 还是出现 CORS 错误？

**检查清单：**
1. ✅ 后端是否启动（`http://localhost:5001`）
2. ✅ `vite.config.js` 中代理配置是否正确
3. ✅ 环境变量是否正确设置
4. ✅ 是否重启了开发服务器

### Q3: 构建后无法连接后端？

**原因：** 生产构建不使用 Vite 代理

**解决：** 
1. 创建 `.env.production` 文件
2. 设置正确的生产环境后端地址
3. 重新构建：

```bash
npm run build
```

### Q4: 后端地址改变了怎么办？

1. **开发环境：** 修改 `vite.config.js` 中的 `target`
2. **生产环境：** 修改 `.env.production` 中的 `VITE_API_BASE_URL`
3. 重启服务器

## 📚 相关文件

- `src/services/api.js` - API 客户端封装
- `vite.config.js` - Vite 配置（包含代理设置）
- `.env.development` - 开发环境变量（需手动创建）
- `.env.production` - 生产环境变量（需手动创建）

## 🔗 后端 CORS 配置

后端已在 `backend/config.py` 中配置 CORS：

```python
CORS_ORIGINS = ['http://localhost:3000', 'http://localhost:8080']
```

如果需要添加其他域名，修改该配置即可。

