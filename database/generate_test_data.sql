-- ===================================================================
-- 生成500个历史预约测试数据
-- ===================================================================

USE visitor_management;

-- 设置随机种子
SET @seed = UNIX_TIMESTAMP();

-- 临时存储地点ID和访客ID
SET @location_ids = '1,2,3,4,5,6,7,8,9';
SET @visitor_ids = '4,5,6,7,8,9,10,11,12,13,14,15';

-- 插入500个预约记录
DELIMITER $$

DROP PROCEDURE IF EXISTS generate_reservations$$
CREATE PROCEDURE generate_reservations()
BEGIN
    DECLARE i INT DEFAULT 1;
    DECLARE random_visitor_id INT;
    DECLARE random_location_id INT;
    DECLARE random_date DATE;
    DECLARE random_start_time TIME;
    DECLARE random_end_time TIME;
    DECLARE random_status VARCHAR(20);
    DECLARE random_visitor_count INT;
    DECLARE random_purpose TEXT;
    DECLARE random_days_ago INT;
    DECLARE purposes TEXT;
    DECLARE purpose_array VARCHAR(1000);
    
    SET purposes = '参观校园,家长会,学术交流,商务洽谈,招生咨询,校园讲座,文化活动,体育赛事,艺术表演,会议研讨';
    
    WHILE i <= 500 DO
        -- 随机选择访客（4-15）
        SET random_visitor_id = 4 + FLOOR(RAND() * 12);
        
        -- 随机选择地点（1-9）
        SET random_location_id = 1 + FLOOR(RAND() * 9);
        
        -- 随机生成过去180天内的日期
        SET random_days_ago = FLOOR(RAND() * 180);
        SET random_date = DATE_SUB(CURDATE(), INTERVAL random_days_ago DAY);
        
        -- 只选择周六和周日
        WHILE DAYOFWEEK(random_date) NOT IN (1, 7) DO
            SET random_days_ago = FLOOR(RAND() * 180);
            SET random_date = DATE_SUB(CURDATE(), INTERVAL random_days_ago DAY);
        END WHILE;
        
        -- 随机生成开放时间内的时间（9:00-18:00）
        SET random_start_time = ADDTIME('09:00:00', SEC_TO_TIME(FLOOR(RAND() * 28800))); -- 0-8小时
        SET random_end_time = ADDTIME(random_start_time, SEC_TO_TIME(3600 + FLOOR(RAND() * 10800))); -- 1-4小时
        
        -- 确保结束时间不超过18:00
        IF random_end_time > '18:00:00' THEN
            SET random_end_time = '18:00:00';
        END IF;
        
        -- 随机访客人数（1-10）
        SET random_visitor_count = 1 + FLOOR(RAND() * 10);
        
        -- 根据日期设置状态（过去的预约应该是completed或cancelled，近期的可能是pending）
        IF random_days_ago > 7 THEN
            -- 过去的预约：80% completed, 15% cancelled, 5% denied
            SET random_status = CASE 
                WHEN RAND() < 0.80 THEN 'completed'
                WHEN RAND() < 0.95 THEN 'cancelled'
                ELSE 'denied'
            END;
        ELSE
            -- 最近的预约：40% completed, 30% approved, 20% pending, 10% cancelled
            SET random_status = CASE 
                WHEN RAND() < 0.40 THEN 'completed'
                WHEN RAND() < 0.70 THEN 'approved'
                WHEN RAND() < 0.90 THEN 'pending'
                ELSE 'cancelled'
            END;
        END IF;
        
        -- 随机选择预约目的
        SET random_purpose = ELT(1 + FLOOR(RAND() * 10), 
            '参观校园', '家长会', '学术交流', '商务洽谈', '招生咨询',
            '校园讲座', '文化活动', '体育赛事', '艺术表演', '会议研讨'
        );
        
        -- 插入预约记录
        INSERT INTO Reservations (
            visitor_id, 
            visit_date, 
            visit_time_start, 
            visit_time_end, 
            location_id, 
            visitor_count, 
            purpose, 
            status,
            created_at,
            updated_at
        ) VALUES (
            random_visitor_id,
            random_date,
            random_start_time,
            random_end_time,
            random_location_id,
            random_visitor_count,
            random_purpose,
            random_status,
            TIMESTAMP(random_date, random_start_time),
            TIMESTAMP(random_date, random_start_time)
        );
        
        -- 为已批准和已完成的预约创建签到记录
        IF random_status IN ('approved', 'completed') THEN
            INSERT INTO CheckIns (
                reservation_id,
                status,
                checkin_time,
                checkout_time,
                notes
            ) VALUES (
                LAST_INSERT_ID(),
                IF(random_status = 'completed', 'checked_out', 'checked_in'),
                IF(random_status = 'completed', 
                   TIMESTAMP(random_date, random_start_time),
                   NULL
                ),
                IF(random_status = 'completed', 
                   TIMESTAMP(random_date, random_end_time),
                   NULL
                ),
                IF(random_status = 'completed', '正常访问完成', NULL)
            );
        END IF;
        
        SET i = i + 1;
    END WHILE;
    
    SELECT CONCAT('成功生成 ', i-1, ' 个预约记录') AS result;
END$$

DELIMITER ;

-- 执行存储过程生成数据
CALL generate_reservations();

-- 清理存储过程
DROP PROCEDURE IF EXISTS generate_reservations;

-- 查看生成结果统计
SELECT 
    '总预约数' AS 统计项,
    COUNT(*) AS 数量
FROM Reservations
UNION ALL
SELECT 
    CONCAT(status, ' 状态') AS 统计项,
    COUNT(*) AS 数量
FROM Reservations
GROUP BY status
UNION ALL
SELECT 
    '总签到记录' AS 统计项,
    COUNT(*) AS 数量
FROM CheckIns;

-- 查看最近30天的预约分布
SELECT 
    visit_date AS 日期,
    COUNT(*) AS 预约数,
    SUM(visitor_count) AS 总访客数
FROM Reservations
WHERE visit_date >= DATE_SUB(CURDATE(), INTERVAL 30 DAY)
GROUP BY visit_date
ORDER BY visit_date DESC
LIMIT 20;

-- 查看各地点的预约分布
SELECT 
    l.location_name AS 地点,
    COUNT(r.reservation_id) AS 预约数,
    SUM(r.visitor_count) AS 总访客数
FROM Reservations r
JOIN Locations l ON r.location_id = l.location_id
GROUP BY l.location_id, l.location_name
ORDER BY 预约数 DESC;

SELECT '✅ 测试数据生成完成！' AS 状态;

