-- =========================================================
-- 删除所有不可用地点的预约数据
-- =========================================================

USE visitor_management;

-- 查看删除前的统计
SELECT 
    '删除前统计' AS 阶段,
    l.location_name AS 地点,
    l.is_available AS 是否可用,
    COUNT(r.reservation_id) AS 预约数
FROM Locations l
LEFT JOIN Reservations r ON l.location_id = r.location_id
WHERE l.is_available = 0
GROUP BY l.location_id, l.location_name, l.is_available;

-- 先删除不可用地点的签到记录
DELETE c FROM CheckIns c
JOIN Reservations r ON c.reservation_id = r.reservation_id
JOIN Locations l ON r.location_id = l.location_id
WHERE l.is_available = 0;

SELECT CONCAT('✅ 已删除 ', ROW_COUNT(), ' 条不可用地点的签到记录') AS 结果;

-- 删除不可用地点的预约
DELETE r FROM Reservations r
JOIN Locations l ON r.location_id = l.location_id
WHERE l.is_available = 0;

SELECT CONCAT('✅ 已删除 ', ROW_COUNT(), ' 条不可用地点的预约记录') AS 结果;

-- 查看删除后的统计
SELECT 
    '删除后统计' AS 阶段,
    COUNT(*) AS 总预约数,
    COUNT(DISTINCT location_id) AS 地点数
FROM Reservations;

-- 按地点统计（验证没有不可用地点）
SELECT 
    l.location_name AS 地点,
    l.is_available AS 可用,
    COUNT(r.reservation_id) AS 预约数
FROM Locations l
LEFT JOIN Reservations r ON l.location_id = r.location_id
GROUP BY l.location_id, l.location_name, l.is_available
ORDER BY l.is_available DESC, 预约数 DESC;

SELECT '🎉 清理完成！现在数据库不包含任何不可用地点的预约数据。' AS 消息;

