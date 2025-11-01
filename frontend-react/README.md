# CUHK(SZ) 访客管理系统 - React前端

基于 React + Vite 构建的现代化前端应用。

## 🚀 快速开始

### 1. 安装依赖

```bash
cd frontend-react
npm install
```

### 2. 启动开发服务器

```bash
npm run dev
```

应用将在 `http://localhost:3000` 启动

### 3. 构建生产版本

```bash
npm run build
```

构建产物将在 `dist/` 目录

## 📁 项目结构

```
frontend-react/
├── src/
│   ├── components/        # 组件
│   │   ├── LoginModal.jsx
│   │   ├── RegisterModal.jsx
│   │   ├── Toast.jsx
│   │   └── *.css
│   ├── pages/            # 页面
│   │   ├── HomePage.jsx
│   │   └── HomePage.css
│   ├── App.jsx           # 主应用
│   ├── main.jsx          # 入口文件
│   └── index.css         # 全局样式
├── index.html            # HTML模板
├── package.json          # 依赖配置
└── vite.config.js        # Vite配置
```

## 🎨 技术栈

- **React 18** - UI框架
- **Vite 5** - 构建工具
- **Axios** - HTTP客户端
- **CSS Modules** - 样式方案

## ⚙️ 配置说明

### API代理

在 `vite.config.js` 中配置了API代理：

```javascript
proxy: {
  '/api': {
    target: 'http://localhost:5000',
    changeOrigin: true
  }
}
```

这样前端请求 `/api/v1/...` 会自动代理到后端 `http://localhost:5000/api/v1/...`

### 环境变量配置

📖 **详细配置说明请查看：[API配置说明.md](./API配置说明.md)**

快速配置：

```bash
# 开发环境（使用 Vite 代理，推荐）
echo "VITE_API_BASE_URL=/api/v1" > .env.development

# 生产环境
echo "VITE_API_BASE_URL=https://your-domain.com/api/v1" > .env.production
```

**默认配置（无需修改）：**
- 开发环境：使用 `/api/v1`（通过 Vite 代理到 `http://localhost:5000`）
- 无需创建 `.env` 文件即可使用

## 🔑 功能特性

- ✅ 用户登录/注册
- ✅ JWT Token管理
- ✅ 模态框组件
- ✅ Toast消息提示
- ✅ 响应式设计
- ✅ CUHK(SZ)官方风格

## 🧪 测试账号

- **管理员**: admin / admin123
- **访客**: zhang_parent / visitor123

## 📝 开发说明

### 添加新页面

1. 在 `src/pages/` 创建新页面组件
2. 创建对应的CSS文件
3. 在路由中注册

### 添加新组件

1. 在 `src/components/` 创建组件
2. 创建对应的CSS文件
3. 在需要的地方导入使用

### API调用

使用项目内封装好的 `authAPI`：

```javascript
import { authAPI } from './services/api'

try {
  const response = await authAPI.login({ username, password })
  console.log(response.data.token)
} catch (error) {
  console.error(error)
}
```

## 🐛 常见问题

### Q: 端口被占用？

修改 `vite.config.js` 中的端口：

```javascript
server: {
  port: 3001  // 改成其他端口
}
```

### Q: API请求失败？

1. 确保后端已启动（`http://localhost:5000`）
2. 检查浏览器控制台的错误信息
3. 检查 `vite.config.js` 中的代理配置

### Q: 如何部署？

```bash
# 构建
npm run build

# 部署dist目录到服务器
# 可以使用nginx、Apache等静态文件服务器
```

## 📚 相关文档

- [React官方文档](https://react.dev/)
- [Vite官方文档](https://vitejs.dev/)
- [项目后端API文档](../API设计文档.md)

## 🔄 开发流程

1. 确保后端已启动
2. 启动前端开发服务器
3. 在浏览器中访问 `http://localhost:3000`
4. 修改代码会自动热更新

---

**开发状态**: ✅ 完成  
**版本**: 1.0.0
