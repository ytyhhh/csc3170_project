-- =========================================================
-- 删除所有工作日（周一到周五）的预约数据
-- 只保留周六日的数据
-- =========================================================

USE visitor_management;

-- 查看删除前的统计
SELECT 
    '删除前统计' AS 阶段,
    COUNT(*) AS 总预约数,
    SUM(CASE WHEN DAYOFWEEK(visit_date) IN (1, 7) THEN 1 ELSE 0 END) AS 周末预约,
    SUM(CASE WHEN DAYOFWEEK(visit_date) NOT IN (1, 7) THEN 1 ELSE 0 END) AS 工作日预约
FROM Reservations;

-- 先删除工作日预约对应的签到记录
DELETE c FROM CheckIns c
JOIN Reservations r ON c.reservation_id = r.reservation_id
WHERE DAYOFWEEK(r.visit_date) NOT IN (1, 7);

SELECT CONCAT('✅ 已删除 ', ROW_COUNT(), ' 条工作日签到记录') AS 结果;

-- 删除所有工作日的预约
DELETE FROM Reservations
WHERE DAYOFWEEK(visit_date) NOT IN (1, 7);  -- 1=周日, 7=周六

SELECT CONCAT('✅ 已删除 ', ROW_COUNT(), ' 条工作日预约记录') AS 结果;

-- 查看删除后的统计
SELECT 
    '删除后统计' AS 阶段,
    COUNT(*) AS 总预约数,
    MIN(visit_date) AS 最早日期,
    MAX(visit_date) AS 最晚日期
FROM Reservations;

-- 按星期几统计（验证只剩周末）
SELECT 
    CASE DAYOFWEEK(visit_date)
        WHEN 1 THEN '周日'
        WHEN 7 THEN '周六'
        ELSE CONCAT('周', DAYOFWEEK(visit_date))
    END AS 星期几,
    COUNT(*) AS 预约数,
    SUM(visitor_count) AS 访客数
FROM Reservations
GROUP BY DAYOFWEEK(visit_date)
ORDER BY DAYOFWEEK(visit_date);

-- 按状态统计
SELECT 
    status AS 状态,
    COUNT(*) AS 预约数
FROM Reservations
GROUP BY status
ORDER BY 预约数 DESC;

SELECT '🎉 清理完成！现在数据库只包含周六日的预约数据。' AS 消息;

