#!/bin/bash

# ===================================================================
# 生成500个历史预约测试数据 - 无密码版本
# ===================================================================

echo "=========================================="
echo "  生成500个历史预约测试数据"
echo "=========================================="
echo ""

# 检查MySQL是否运行
if ! command -v mysql &> /dev/null; then
    echo "❌ 错误：未找到MySQL命令"
    echo "请确保MySQL已安装并在PATH中"
    exit 1
fi

# 检查文件是否存在
if [ ! -f "generate_test_data.sql" ]; then
    echo "❌ 错误：未找到 generate_test_data.sql 文件"
    echo "请确保在 database 目录下运行此脚本"
    exit 1
fi

echo "📊 准备生成测试数据..."
echo ""
echo "数据特点："
echo "  • 数量：500个预约记录"
echo "  • 时间跨度：过去180天"
echo "  • 日期：仅周六日（公休日）"
echo "  • 时间范围：09:00-18:00"
echo "  • 状态分布：pending, approved, denied, completed, cancelled"
echo ""
echo "🔄 开始执行..."
echo ""

# 执行SQL脚本（无密码）
mysql -u root visitor_management < generate_test_data.sql

# 检查执行结果
if [ $? -eq 0 ]; then
    echo ""
    echo "=========================================="
    echo "  ✅ 测试数据生成成功！"
    echo "=========================================="
    echo ""
    echo "现在您可以："
    echo "  1. 刷新前端页面查看仪表盘图表"
    echo "  2. 访问数据分析页面查看统计"
    echo "  3. 查看预约管理页面的历史数据"
    echo ""
    echo "提示：使用管理员账号登录"
    echo "  用户名：admin_test"
    echo "  密码：admin123"
    echo ""
else
    echo ""
    echo "=========================================="
    echo "  ❌ 数据生成失败"
    echo "=========================================="
    echo ""
    echo "可能的原因："
    echo "  1. MySQL服务未运行"
    echo "  2. 数据库不存在"
    echo "  3. 权限不足"
    echo ""
    echo "请检查错误信息并重试"
    exit 1
fi

