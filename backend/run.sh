#!/bin/bash

# CUHK(SZ) 访客管理系统 - 启动脚本

echo "========================================="
echo "  CUHK(SZ) 访客管理系统后端启动"
echo "========================================="
echo ""

# 检查Python是否安装
if ! command -v python3 &> /dev/null; then
    echo "❌ 错误：未安装Python3"
    echo "请先安装Python 3.8+"
    exit 1
fi

# 检查虚拟环境
if [ ! -d "venv" ]; then
    echo "📦 创建虚拟环境..."
    python3 -m venv venv
fi

# 激活虚拟环境
echo "🔧 激活虚拟环境..."
source venv/bin/activate

# 安装依赖
if [ ! -f "venv/installed" ]; then
    echo "📥 安装依赖包..."
    pip install -r requirements.txt
    touch venv/installed
else
    echo "✅ 依赖已安装"
fi

# 检查环境变量文件
if [ ! -f ".env" ]; then
    echo "⚠️  警告：未找到.env文件"
    echo "正在复制.env.example..."
    cp .env.example .env
    echo "❗ 请编辑.env文件，填写数据库配置"
    echo "完成后重新运行此脚本"
    exit 1
fi

# 创建日志目录
if [ ! -d "logs" ]; then
    mkdir logs
    echo "📁 创建日志目录"
fi

echo ""
echo "🚀 启动Flask应用..."
echo "访问地址: http://localhost:5001"
echo "API文档: http://localhost:5001/api/v1"
echo ""
echo "注意：使用5001端口避免macOS AirPlay占用5000端口"
echo "按 Ctrl+C 停止服务器"
echo ""

# 启动应用
export FLASK_APP=app.py
export FLASK_ENV=development
python app.py

