#!/bin/bash

# 为地点表添加英文字段的脚本

echo "正在为地点表添加英文字段..."

# 执行SQL脚本
mysql -u root -p visitor_management < /Users/a123/Desktop/csc3170/project/database/10_add_english_fields.sql

if [ $? -eq 0 ]; then
    echo "✅ 英文字段添加成功！"
    echo "请刷新前端页面，切换语言查看效果。"
else
    echo "❌ 添加失败，请检查MySQL连接和权限。"
fi

