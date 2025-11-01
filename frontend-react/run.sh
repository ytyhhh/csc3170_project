#!/bin/bash

echo "========================================="
echo "  CUHK(SZ) 访客管理系统 - React前端启动"
echo "========================================="
echo ""

# 检查Node.js是否安装
if ! command -v node &> /dev/null; then
    echo "❌ 错误：未安装Node.js"
    echo "请先安装Node.js 16+"
    echo "下载地址: https://nodejs.org/"
    exit 1
fi

echo "✅ Node版本: $(node -v)"
echo "✅ NPM版本: $(npm -v)"
echo ""

# 检查node_modules
if [ ! -d "node_modules" ]; then
    echo "📦 安装依赖包..."
    # 使用临时缓存目录避免权限问题
    npm install --cache /tmp/npm-cache
else
    echo "✅ 依赖已安装"
fi

echo ""
echo "🚀 启动开发服务器..."
echo "访问地址: http://localhost:3000"
echo "后端地址: http://localhost:5000"
echo ""
echo "按 Ctrl+C 停止服务器"
echo ""

npm run dev
