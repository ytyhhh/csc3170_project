#!/bin/bash

# CUHK(SZ) Visitor Management System - React Frontend Startup Script
# 快速启动脚本

echo "========================================="
echo "  CUHK(SZ) 访客管理系统 - React前端"
echo "========================================="
echo ""

# 检查 Node.js 是否安装
if ! command -v node &> /dev/null; then
    echo "❌ 错误: 未检测到 Node.js"
    echo "请先安装 Node.js (推荐版本: 18.x 或更高)"
    echo "下载地址: https://nodejs.org/"
    exit 1
fi

echo "✓ Node.js 版本: $(node -v)"
echo "✓ npm 版本: $(npm -v)"
echo ""

# 检查是否已安装依赖
if [ ! -d "node_modules" ]; then
    echo "📦 首次运行，正在安装依赖..."
    echo ""
    npm install
    if [ $? -ne 0 ]; then
        echo ""
        echo "❌ 依赖安装失败"
        exit 1
    fi
    echo ""
    echo "✅ 依赖安装完成"
else
    echo "✓ 依赖已安装"
fi

echo ""
echo "========================================="
echo "  启动开发服务器..."
echo "========================================="
echo ""
echo "🌐 前端地址: http://localhost:3000"
echo "📡 后端地址: http://localhost:5000 (需要单独启动)"
echo ""
echo "⚡ 启动中，请稍候..."
echo ""

# 启动开发服务器
npm run dev

