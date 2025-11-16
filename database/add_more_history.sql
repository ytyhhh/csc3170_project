-- =========================================================
-- 增加更多历史预约数据，让预测更有变化
-- =========================================================

USE visitor_management;

DELIMITER //

DROP PROCEDURE IF EXISTS add_varied_history_data//

CREATE PROCEDURE add_varied_history_data()
BEGIN
    DECLARE i INT DEFAULT 0;
    DECLARE random_date DATE;
    DECLARE random_location INT;
    DECLARE random_visitor INT;
    DECLARE random_count INT;
    DECLARE random_status VARCHAR(20);
    DECLARE start_hour INT;
    DECLARE end_hour INT;
    DECLARE day_of_week INT;
    DECLARE weeks_ago INT;
    
    -- 生成过去84天的更多历史数据（约300条）
    WHILE i < 300 DO
        -- 随机选择过去1-84天的某一天
        SET random_date = DATE_SUB(CURDATE(), INTERVAL FLOOR(1 + RAND() * 84) DAY);
        
        -- 只保留周末（周六=7，周日=1）
        IF DAYOFWEEK(random_date) IN (1, 7) THEN
            
            -- 随机选择地点（1-9，排除10和11）
            SET random_location = FLOOR(1 + RAND() * 9);
            
            -- 随机选择访客（4-15）
            SET random_visitor = FLOOR(4 + RAND() * 12);
            
            -- 根据地点和时间段调整访客数量，制造差异
            -- 热门地点（道远楼=1，会议楼=3）访客更多
            -- 最近的周末访客数量增长
            SET weeks_ago = FLOOR(DATEDIFF(CURDATE(), random_date) / 7);
            
            IF random_location IN (1, 3) THEN
                -- 热门地点
                IF weeks_ago <= 4 THEN
                    SET random_count = FLOOR(6 + RAND() * 12); -- 6-17人（最近，更多）
                ELSE
                    SET random_count = FLOOR(3 + RAND() * 8); -- 3-10人
                END IF;
            ELSE
                -- 普通地点
                IF weeks_ago <= 4 THEN
                    SET random_count = FLOOR(4 + RAND() * 9); -- 4-12人（最近，增长）
                ELSE
                    SET random_count = FLOOR(2 + RAND() * 6); -- 2-7人
                END IF;
            END IF;
            
            -- 周日访客相对少一些
            IF DAYOFWEEK(random_date) = 1 THEN
                SET random_count = FLOOR(random_count * 0.8);
                IF random_count < 1 THEN
                    SET random_count = 1;
                END IF;
            END IF;
            
            -- 时间段（9-18点）
            SET start_hour = FLOOR(9 + RAND() * 6);
            SET end_hour = FLOOR(start_hour + 1 + RAND() * 3);
            IF end_hour > 18 THEN
                SET end_hour = 18;
            END IF;
            
            -- 状态（大部分完成，少量取消）
            IF RAND() > 0.85 THEN
                SET random_status = 'cancelled';
            ELSE
                SET random_status = 'completed';
            END IF;
            
            -- 插入预约
            INSERT INTO Reservations (
                visitor_id,
                location_id,
                visit_date,
                visit_time_start,
                visit_time_end,
                purpose,
                visitor_count,
                status,
                created_at,
                updated_at
            ) VALUES (
                random_visitor,
                random_location,
                random_date,
                MAKETIME(start_hour, FLOOR(RAND() * 60), FLOOR(RAND() * 60)),
                MAKETIME(end_hour, FLOOR(RAND() * 60), FLOOR(RAND() * 60)),
                ELT(FLOOR(1 + RAND() * 10), '参观校园', '家长会', '学术交流', '商务洽谈', '招生咨询', 
                    '校园讲座', '文化活动', '体育赛事', '艺术表演', '会议研讨'),
                random_count,
                random_status,
                DATE_SUB(random_date, INTERVAL FLOOR(1 + RAND() * 7) DAY),
                NOW()
            );
            
            -- 如果是completed状态，添加签到记录
            IF random_status = 'completed' THEN
                INSERT INTO CheckIns (
                    reservation_id,
                    checkin_time,
                    status
                ) VALUES (
                    LAST_INSERT_ID(),
                    CONCAT(random_date, ' ', MAKETIME(start_hour, FLOOR(RAND() * 60), FLOOR(RAND() * 60))),
                    'checked_in'
                );
            END IF;
            
            SET i = i + 1;
        END IF;
    END WHILE;
    
    -- 显示统计
    SELECT 
        '✅ 成功添加历史数据' AS Status,
        COUNT(*) AS '新增预约数',
        MIN(visit_date) AS '最早日期',
        MAX(visit_date) AS '最晚日期'
    FROM Reservations
    WHERE created_at >= DATE_SUB(NOW(), INTERVAL 1 MINUTE);
    
    -- 按地点统计
    SELECT 
        l.location_name AS 地点,
        COUNT(*) AS 预约数,
        SUM(r.visitor_count) AS 总访客数,
        AVG(r.visitor_count) AS 平均访客数
    FROM Reservations r
    JOIN Locations l ON r.location_id = l.location_id
    WHERE r.created_at >= DATE_SUB(NOW(), INTERVAL 1 MINUTE)
    GROUP BY l.location_id, l.location_name
    ORDER BY 预约数 DESC;
    
    -- 按日期范围统计
    SELECT 
        '最近2周' AS 时间段,
        COUNT(*) AS 预约数,
        SUM(visitor_count) AS 访客数
    FROM Reservations
    WHERE visit_date >= DATE_SUB(CURDATE(), INTERVAL 14 DAY)
      AND status IN ('approved', 'completed')
    UNION ALL
    SELECT 
        '2-4周前' AS 时间段,
        COUNT(*) AS 预约数,
        SUM(visitor_count) AS 访客数
    FROM Reservations
    WHERE visit_date BETWEEN DATE_SUB(CURDATE(), INTERVAL 28 DAY) AND DATE_SUB(CURDATE(), INTERVAL 15 DAY)
      AND status IN ('approved', 'completed')
    UNION ALL
    SELECT 
        '4-8周前' AS 时间段,
        COUNT(*) AS 预约数,
        SUM(visitor_count) AS 访客数
    FROM Reservations
    WHERE visit_date BETWEEN DATE_SUB(CURDATE(), INTERVAL 56 DAY) AND DATE_SUB(CURDATE(), INTERVAL 29 DAY)
      AND status IN ('approved', 'completed');
    
END//

DELIMITER ;

-- 执行存储过程
CALL add_varied_history_data();

-- 清理
DROP PROCEDURE IF EXISTS add_varied_history_data;

SELECT '🎉 历史数据增强完成！现在预测会更有变化。' AS Message;

