# 生成500个历史预约测试数据

## 🚀 快速执行

在终端中运行以下命令：

```bash
cd /Users/a123/Desktop/csc3170/project/database
mysql -u root -p visitor_management < generate_test_data.sql
```

输入MySQL密码后，脚本将自动执行。

## 📊 生成的数据特点

### 数量
- **500个历史预约记录**
- 时间跨度：**过去180天内的周六日**
- 自动生成对应的签到记录

### 数据分布

#### 时间分布
- 过去7天以前：主要是 `completed`（80%）、`cancelled`（15%）、`denied`（5%）
- 最近7天：`completed`（40%）、`approved`（30%）、`pending`（20%）、`cancelled`（10%）

#### 访客和地点
- **访客**：随机从12个访客用户中选择（user_id 4-15）
- **地点**：随机从9个地点中选择（location_id 1-9）
- **访客人数**：随机 1-10 人

#### 时间段
- **预约日期**：仅限周六日（公休日）
- **时间范围**：09:00 - 18:00
- **时长**：1-4小时

#### 预约目的
随机选择以下之一：
- 参观校园
- 家长会
- 学术交流
- 商务洽谈
- 招生咨询
- 校园讲座
- 文化活动
- 体育赛事
- 艺术表演
- 会议研讨

## 📈 执行后会显示

### 1. 生成结果
```
成功生成 500 个预约记录
```

### 2. 统计信息
- 总预约数
- 各状态分布（pending, approved, denied, completed, cancelled）
- 总签到记录数

### 3. 最近30天预约分布
显示每天的预约数和总访客数

### 4. 各地点预约分布
显示每个地点的预约数和总访客数

## ✅ 验证数据

执行后可以运行以下SQL验证：

```sql
-- 查看总预约数
SELECT COUNT(*) AS 总预约数 FROM Reservations;

-- 查看各状态分布
SELECT status, COUNT(*) AS 数量 
FROM Reservations 
GROUP BY status;

-- 查看最近的预约
SELECT 
    r.reservation_id,
    u.username AS 访客,
    l.location_name AS 地点,
    r.visit_date AS 日期,
    r.status AS 状态,
    r.visitor_count AS 访客数
FROM Reservations r
JOIN Users u ON r.visitor_id = u.user_id
JOIN Locations l ON r.location_id = l.location_id
ORDER BY r.created_at DESC
LIMIT 20;
```

## 🎯 用途

这些测试数据可以用于：
1. ✅ 测试仪表盘的访客趋势图表
2. ✅ 测试地点使用分布图表
3. ✅ 测试数据分析页面的各种统计
4. ✅ 测试预约管理功能
5. ✅ 测试签到统计功能
6. ✅ 演示系统的实际使用效果

## 🔄 重新生成

如果需要重新生成数据，可以先清空现有数据：

```sql
-- 谨慎操作！这将删除所有预约和签到数据
DELETE FROM CheckIns WHERE reservation_id > 0;
DELETE FROM Reservations WHERE reservation_id > 0;
ALTER TABLE Reservations AUTO_INCREMENT = 1;
ALTER TABLE CheckIns AUTO_INCREMENT = 1;
```

然后重新运行生成脚本。

## ⚠️ 注意事项

1. 确保MySQL服务正在运行
2. 确保有足够的数据库权限
3. 生成数据需要几秒钟时间，请耐心等待
4. 生成的数据是随机的，每次运行结果会不同

