@echo off
chcp 65001 >nul
title CUHK(SZ) 访客管理系统 - React前端

echo =========================================
echo   CUHK(SZ) 访客管理系统 - React前端
echo =========================================
echo.

REM 检查 Node.js 是否安装
where node >nul 2>nul
if %errorlevel% neq 0 (
    echo ❌ 错误: 未检测到 Node.js
    echo 请先安装 Node.js ^(推荐版本: 18.x 或更高^)
    echo 下载地址: https://nodejs.org/
    pause
    exit /b 1
)

echo ✓ Node.js 已安装
node -v
echo ✓ npm 已安装
npm -v
echo.

REM 检查是否已安装依赖
if not exist "node_modules\" (
    echo 📦 首次运行，正在安装依赖...
    echo.
    call npm install
    if %errorlevel% neq 0 (
        echo.
        echo ❌ 依赖安装失败
        pause
        exit /b 1
    )
    echo.
    echo ✅ 依赖安装完成
) else (
    echo ✓ 依赖已安装
)

echo.
echo =========================================
echo   启动开发服务器...
echo =========================================
echo.
echo 🌐 前端地址: http://localhost:3000
echo 📡 后端地址: http://localhost:5000 ^(需要单独启动^)
echo.
echo ⚡ 启动中，请稍候...
echo.

REM 启动开发服务器
npm run dev

