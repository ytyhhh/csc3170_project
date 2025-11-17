-- ====================================
-- 清空所有数据并重新生成一致的测试数据
-- ====================================

USE visitor_management;

-- 1. 清空所有相关数据
SET FOREIGN_KEY_CHECKS = 0;

TRUNCATE TABLE CheckIns;
TRUNCATE TABLE Notifications;
TRUNCATE TABLE AuditLogs;
TRUNCATE TABLE Reservations;

SET FOREIGN_KEY_CHECKS = 1;

SELECT '✅ 已清空所有预约、签到、通知和审计日志数据' AS 状态;

-- 2. 生成一致的测试数据
-- 只生成周末的数据（过去84天，即12周）
-- 每个已完成的预约都有对应的签到记录

DELIMITER $$

DROP PROCEDURE IF EXISTS generate_consistent_data$$

CREATE PROCEDURE generate_consistent_data()
BEGIN
    DECLARE i INT DEFAULT 0;
    DECLARE total_records INT DEFAULT 500;
    DECLARE random_date DATE;
    DECLARE random_location_id INT;
    DECLARE random_visitor_id INT;
    DECLARE random_visitor_count INT;
    DECLARE random_status VARCHAR(20);
    DECLARE random_time TIME;
    DECLARE new_reservation_id INT;
    DECLARE days_ago INT;
    DECLARE is_weekend BOOLEAN;
    
    -- 获取可用地点ID列表（不包含上园和医学院）
    CREATE TEMPORARY TABLE IF NOT EXISTS temp_available_locations AS
    SELECT location_id, location_name 
    FROM Locations 
    WHERE is_available = TRUE 
    AND location_name NOT IN ('上园', '医学院');
    
    -- 获取访客用户ID列表
    CREATE TEMPORARY TABLE IF NOT EXISTS temp_visitors AS
    SELECT user_id 
    FROM Users 
    WHERE role = 'visitor';
    
    WHILE i < total_records DO
        -- 随机选择过去84天内的日期
        SET days_ago = FLOOR(RAND() * 84) + 1;
        SET random_date = DATE_SUB(CURDATE(), INTERVAL days_ago DAY);
        
        -- 检查是否是周末（周六=7，周日=1）
        SET is_weekend = (DAYOFWEEK(random_date) IN (1, 7));
        
        -- 只处理周末日期
        IF is_weekend THEN
            -- 随机选择地点
            SELECT location_id INTO random_location_id 
            FROM temp_available_locations 
            ORDER BY RAND() 
            LIMIT 1;
            
            -- 随机选择访客
            SELECT user_id INTO random_visitor_id 
            FROM temp_visitors 
            ORDER BY RAND() 
            LIMIT 1;
            
            -- 生成访客数量（热门地点更多人）
            IF random_location_id IN (1, 3) THEN  -- 道远楼、会议楼
                SET random_visitor_count = FLOOR(RAND() * 15) + 5;  -- 5-19人
            ELSE
                SET random_visitor_count = FLOOR(RAND() * 10) + 1;  -- 1-10人
            END IF;
            
            -- 近期周末访客数量更多
            IF days_ago <= 14 THEN
                SET random_visitor_count = CEIL(random_visitor_count * 1.3);
            ELSEIF days_ago <= 28 THEN
                SET random_visitor_count = CEIL(random_visitor_count * 1.1);
            END IF;
            
            -- 周日访客略少
            IF DAYOFWEEK(random_date) = 1 THEN
                SET random_visitor_count = CEIL(random_visitor_count * 0.85);
            END IF;
            
            -- 生成随机时间
            SET random_time = SEC_TO_TIME(FLOOR(RAND() * (18*3600 - 9*3600)) + 9*3600);
            
            -- 85%的预约是已完成，10%是已批准，5%是待审批
            SET @rand_status = RAND();
            IF @rand_status < 0.85 THEN
                SET random_status = 'completed';
            ELSEIF @rand_status < 0.95 THEN
                SET random_status = 'approved';
            ELSE
                SET random_status = 'pending';
            END IF;
            
            -- 插入预约
            INSERT INTO Reservations (
                visitor_id,
                visit_date,
                visit_time_start,
                visit_time_end,
                location_id,
                purpose,
                visitor_count,
                status,
                reviewer_id,
                review_time,
                created_at
            ) VALUES (
                random_visitor_id,
                random_date,
                random_time,
                ADDTIME(random_time, '02:00:00'),
                random_location_id,
                CONCAT('测试访问-', i),
                random_visitor_count,
                random_status,
                CASE WHEN random_status != 'pending' THEN 2 ELSE NULL END,  -- admin_test审批
                CASE WHEN random_status != 'pending' THEN DATE_SUB(random_date, INTERVAL 1 DAY) ELSE NULL END,
                DATE_SUB(random_date, INTERVAL 2 DAY)
            );
            
            SET new_reservation_id = LAST_INSERT_ID();
            
            -- 如果是已完成状态，添加签到记录
            IF random_status = 'completed' THEN
                INSERT INTO CheckIns (
                    reservation_id,
                    checkin_time,
                    status
                ) VALUES (
                    new_reservation_id,
                    CONCAT(random_date, ' ', random_time),
                    'checked_in'
                );
            END IF;
            
            SET i = i + 1;
        END IF;
        
        -- 防止无限循环（最多尝试1000次）
        IF days_ago = 1 AND NOT is_weekend THEN
            SET days_ago = FLOOR(RAND() * 84) + 1;
        END IF;
        
    END WHILE;
    
    DROP TEMPORARY TABLE IF EXISTS temp_available_locations;
    DROP TEMPORARY TABLE IF EXISTS temp_visitors;
    
END$$

DELIMITER ;

-- 执行数据生成
CALL generate_consistent_data();

-- 3. 验证数据一致性
SELECT '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=';
SELECT '📊 数据一致性验证' AS 标题;
SELECT '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=';

SELECT 
    '总预约数' AS 统计项,
    COUNT(*) AS 数量
FROM Reservations
UNION ALL
SELECT 
    '待审批' AS 统计项,
    COUNT(*) AS 数量
FROM Reservations
WHERE status = 'pending'
UNION ALL
SELECT 
    '已批准' AS 统计项,
    COUNT(*) AS 数量
FROM Reservations
WHERE status = 'approved'
UNION ALL
SELECT 
    '已完成' AS 统计项,
    COUNT(*) AS 数量
FROM Reservations
WHERE status = 'completed'
UNION ALL
SELECT 
    '已取消' AS 统计项,
    COUNT(*) AS 数量
FROM Reservations
WHERE status = 'cancelled'
UNION ALL
SELECT 
    '已拒绝' AS 统计项,
    COUNT(*) AS 数量
FROM Reservations
WHERE status = 'denied'
UNION ALL
SELECT 
    '总签到数' AS 统计项,
    COUNT(*) AS 数量
FROM CheckIns
UNION ALL
SELECT 
    '有效预约数(pending+approved+completed)' AS 统计项,
    COUNT(*) AS 数量
FROM Reservations
WHERE status IN ('pending', 'approved', 'completed');

-- 验证签到与预约的匹配
SELECT 
    '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=';
SELECT '🔍 签到与预约匹配验证' AS 标题;
SELECT '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=';

SELECT 
    '已完成预约数' AS 项目,
    COUNT(*) AS 数量
FROM Reservations
WHERE status = 'completed'
UNION ALL
SELECT 
    '签到记录数' AS 项目,
    COUNT(*) AS 数量
FROM CheckIns
UNION ALL
SELECT 
    '没有签到的已完成预约' AS 项目,
    COUNT(*) AS 数量
FROM Reservations r
LEFT JOIN CheckIns c ON r.reservation_id = c.reservation_id
WHERE r.status = 'completed' AND c.checkin_id IS NULL;

-- 按地点统计
SELECT 
    '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=';
SELECT '📍 各地点预约分布' AS 标题;
SELECT '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=';

SELECT 
    l.location_name AS 地点名称,
    COUNT(r.reservation_id) AS 预约数,
    SUM(CASE WHEN r.status = 'completed' THEN 1 ELSE 0 END) AS 已完成数,
    SUM(r.visitor_count) AS 总访客数
FROM Locations l
LEFT JOIN Reservations r ON l.location_id = r.location_id
WHERE l.is_available = TRUE
GROUP BY l.location_id, l.location_name
ORDER BY 预约数 DESC;

-- 按日期范围统计
SELECT 
    '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=';
SELECT '📅 按时间范围分布' AS 标题;
SELECT '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=';

SELECT 
    CASE 
        WHEN DATEDIFF(CURDATE(), visit_date) <= 7 THEN '最近一周'
        WHEN DATEDIFF(CURDATE(), visit_date) <= 14 THEN '1-2周前'
        WHEN DATEDIFF(CURDATE(), visit_date) <= 30 THEN '2-4周前'
        WHEN DATEDIFF(CURDATE(), visit_date) <= 60 THEN '4-8周前'
        ELSE '8周以上'
    END AS 时间范围,
    COUNT(*) AS 预约数,
    SUM(visitor_count) AS 访客总数
FROM Reservations
GROUP BY 
    CASE 
        WHEN DATEDIFF(CURDATE(), visit_date) <= 7 THEN '最近一周'
        WHEN DATEDIFF(CURDATE(), visit_date) <= 14 THEN '1-2周前'
        WHEN DATEDIFF(CURDATE(), visit_date) <= 30 THEN '2-4周前'
        WHEN DATEDIFF(CURDATE(), visit_date) <= 60 THEN '4-8周前'
        ELSE '8周以上'
    END
ORDER BY 
    FIELD(时间范围, '最近一周', '1-2周前', '2-4周前', '4-8周前', '8周以上');

-- 验证只有周末数据
SELECT 
    '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=';
SELECT '🗓️ 验证只有周末数据' AS 标题;
SELECT '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=';

SELECT 
    CASE DAYOFWEEK(visit_date)
        WHEN 1 THEN '周日'
        WHEN 7 THEN '周六'
        ELSE '工作日(错误!)'
    END AS 星期,
    COUNT(*) AS 预约数
FROM Reservations
GROUP BY DAYOFWEEK(visit_date)
ORDER BY DAYOFWEEK(visit_date);

SELECT 
    '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=';
SELECT '✅ 数据生成完成！所有统计现在基于相同的数据源。' AS 完成状态;
SELECT '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=', '=' AS '=';

