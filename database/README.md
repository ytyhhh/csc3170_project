# 数据库脚本说明

本文件夹包含所有数据库相关的SQL脚本。

## 📋 脚本列表

### 🚀 一键安装
- **00_setup_all.sql** - 一键执行所有脚本（推荐使用）

### 📊 基础脚本（按顺序执行）
1. **01_create_tables.sql** - 创建所有数据表
2. **02_triggers.sql** - 创建触发器（7个）
3. **03_stored_procedures.sql** - 创建存储过程（11个）
4. **04_views_and_indexes.sql** - 创建视图和索引（8个视图）
5. **05_sample_data.sql** - 插入测试数据
6. **06_complex_queries.sql** - 复杂查询示例（18个）

---

## 🔧 快速开始

### 方式一：一键安装（推荐）
```bash
mysql -u root -p < 00_setup_all.sql
```

### 方式二：逐步安装
```bash
# 1. 登录MySQL
mysql -u root -p

# 2. 依次执行脚本
source 01_create_tables.sql
source 02_triggers.sql
source 03_stored_procedures.sql
source 04_views_and_indexes.sql
source 05_sample_data.sql
```

---

## ✅ 验证安装

```sql
-- 检查表
USE visitor_management;
SHOW TABLES;

-- 检查数据
SELECT COUNT(*) FROM Users;
SELECT COUNT(*) FROM Locations;
SELECT COUNT(*) FROM Reservations;

-- 测试视图
SELECT * FROM v_today_visitors;
SELECT * FROM v_pending_reservations;

-- 测试存储过程
CALL sp_generate_visitor_report('2025-01-01', '2025-12-31');
```

---

## 📖 脚本详细说明

### 01_create_tables.sql
创建8张核心表：
- Users（用户表）
- Locations（地点表）
- Reservations（预约表）
- CheckIns（签到表）
- Notifications（通知表）
- AuditLogs（审计日志表）
- Blacklist（黑名单表）
- SystemConfig（系统配置表）

### 02_triggers.sql
创建7个触发器：
- 预约后自动通知
- 预约状态更新通知
- 黑名单检查
- 容量限制检查
- 预约修改验证
- 签出自动完成
- 用户删除日志

### 03_stored_procedures.sql
创建11个存储过程：
- 批量审批/拒绝预约
- 生成访客/地点统计报表
- 时间冲突检查
- 自动取消逾期预约
- 发送提醒通知
- 访客签到/签出
- 等等...

### 04_views_and_indexes.sql
创建8个视图和多个索引：
- 待审批预约列表
- 今日访客列表
- 访客流量仪表板
- 地点使用情况
- 月度统计
- 逾期预约列表
- 等等...

### 05_sample_data.sql
插入完整测试数据：
- 16个用户（3管理员 + 12访客 + 1黑名单）
- 12个地点
- 23个预约（各种状态）
- 8个签到记录
- 通知和日志记录

### 06_complex_queries.sql
18个复杂查询示例：
- 多表连接查询
- 子查询和相关子查询
- 窗口函数应用
- 时间序列分析
- 聚合和分组
- 全文搜索
- 异常检测

---

## 🔄 重置数据库

如果需要重置数据库：

```bash
# 方式一：删除数据库重新创建
mysql -u root -p -e "DROP DATABASE IF EXISTS visitor_management;"
mysql -u root -p < 00_setup_all.sql

# 方式二：仅重置数据
mysql -u root -p visitor_management < 05_sample_data.sql
```

---

## 💡 注意事项

1. **执行顺序很重要**：必须按01-06的顺序执行
2. **权限要求**：需要CREATE、ALTER、DROP、INSERT等权限
3. **MySQL版本**：需要MySQL 8.0+
4. **字符集**：使用UTF-8 (utf8mb4)
5. **备份建议**：执行前建议备份现有数据

---

## 📞 问题排查

### 常见问题

**Q: 执行脚本时报错"database not exists"？**
A: 确保先执行了01_create_tables.sql创建数据库

**Q: 触发器创建失败？**
A: 检查MySQL版本是否为8.0+，检查是否有TRIGGER权限

**Q: 存储过程无法创建？**
A: 确保delimiter设置正确，检查是否有CREATE ROUTINE权限

**Q: 视图创建失败？**
A: 确保所有表都已创建，检查表名和字段名是否正确

---

**最后更新**: 2025-11-01  
**数据库版本**: v1.0

