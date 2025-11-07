-- =========================================================
-- CUHK(SZ) 访客管理系统 - 高级存储过程
-- 版本: 2.0
-- 日期: 2025-11-07
-- 用途：使用CTE、窗口函数等高级SQL特性优化复杂查询
-- =========================================================

USE visitor_management;

DELIMITER //

-- =========================================================
-- 1. 访客活跃度分析（使用窗口函数）
-- =========================================================

CREATE PROCEDURE sp_analyze_visitor_activity(
    IN p_start_date DATE,
    IN p_end_date DATE
)
BEGIN
    /*
     * 分析访客活跃度，包括：
     * - 预约频率
     * - 平均预约时长
     * - 签到率
     * - 活跃度排名
     */
    
    WITH visitor_stats AS (
        SELECT 
            r.visitor_id,
            u.username,
            u.email,
            u.affiliation,
            COUNT(r.reservation_id) AS total_reservations,
            COUNT(CASE WHEN r.status = 'completed' THEN 1 END) AS completed_count,
            COUNT(CASE WHEN c.status = 'checked_in' THEN 1 END) AS checkin_count,
            AVG(TIMESTAMPDIFF(HOUR, r.visit_time_start, r.visit_time_end)) AS avg_duration_hours,
            MIN(r.visit_date) AS first_visit,
            MAX(r.visit_date) AS last_visit,
            DATEDIFF(MAX(r.visit_date), MIN(r.visit_date)) AS active_days
        FROM Reservations r
        JOIN Users u ON r.visitor_id = u.user_id
        LEFT JOIN CheckIns c ON r.reservation_id = c.reservation_id
        WHERE r.visit_date BETWEEN p_start_date AND p_end_date
        GROUP BY r.visitor_id, u.username, u.email, u.affiliation
    ),
    ranked_visitors AS (
        SELECT 
            *,
            -- 计算签到率
            ROUND(checkin_count * 100.0 / NULLIF(completed_count, 0), 2) AS checkin_rate,
            -- 计算活跃度评分
            (total_reservations * 2 + checkin_count * 3) AS activity_score,
            -- 排名
            ROW_NUMBER() OVER (ORDER BY total_reservations DESC) AS activity_rank,
            -- 同比分析
            PERCENT_RANK() OVER (ORDER BY total_reservations) AS percentile_rank
        FROM visitor_stats
    )
    SELECT 
        visitor_id,
        username,
        email,
        affiliation,
        total_reservations,
        completed_count,
        checkin_count,
        checkin_rate,
        avg_duration_hours,
        first_visit,
        last_visit,
        active_days,
        activity_score,
        activity_rank,
        ROUND(percentile_rank * 100, 2) AS top_percentage,
        -- 活跃度等级
        CASE 
            WHEN activity_score >= 50 THEN '非常活跃'
            WHEN activity_score >= 20 THEN '活跃'
            WHEN activity_score >= 10 THEN '一般'
            ELSE '不活跃'
        END AS activity_level
    FROM ranked_visitors
    ORDER BY activity_score DESC;
    
END//


-- =========================================================
-- 2. 地点利用率分析（使用窗口函数）
-- =========================================================

CREATE PROCEDURE sp_analyze_location_utilization(
    IN p_year INT,
    IN p_month INT
)
BEGIN
    /*
     * 分析地点利用率，包括：
     * - 预约次数
     * - 使用时长
     * - 平均访客数
     * - 利用率趋势
     */
    
    WITH daily_usage AS (
        SELECT 
            l.location_id,
            l.location_name,
            l.building,
            l.capacity,
            r.visit_date,
            COUNT(r.reservation_id) AS daily_reservations,
            SUM(r.visitor_count) AS daily_visitors,
            SUM(TIMESTAMPDIFF(HOUR, r.visit_time_start, r.visit_time_end)) AS daily_hours
        FROM Locations l
        LEFT JOIN Reservations r ON l.location_id = r.location_id
        WHERE YEAR(r.visit_date) = p_year
          AND MONTH(r.visit_date) = p_month
          AND r.status IN ('approved', 'completed')
        GROUP BY l.location_id, l.location_name, l.building, l.capacity, r.visit_date
    ),
    monthly_stats AS (
        SELECT 
            location_id,
            location_name,
            building,
            capacity,
            SUM(daily_reservations) AS total_reservations,
            AVG(daily_reservations) AS avg_daily_reservations,
            SUM(daily_visitors) AS total_visitors,
            AVG(daily_visitors) AS avg_daily_visitors,
            SUM(daily_hours) AS total_usage_hours,
            -- 计算移动平均（7天）
            AVG(daily_reservations) OVER (
                PARTITION BY location_id 
                ORDER BY visit_date
                ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
            ) AS moving_avg_7days
        FROM daily_usage
        GROUP BY location_id, location_name, building, capacity
    ),
    ranked_locations AS (
        SELECT 
            *,
            -- 利用率 = 实际使用小时 / (容量 * 营业天数 * 营业小时)
            ROUND(total_usage_hours / (capacity * 30 * 9) * 100, 2) AS utilization_rate,
            -- 排名
            RANK() OVER (ORDER BY total_reservations DESC) AS popularity_rank,
            DENSE_RANK() OVER (ORDER BY total_visitors DESC) AS visitor_rank
        FROM monthly_stats
    )
    SELECT 
        location_id,
        location_name,
        building,
        capacity,
        total_reservations,
        ROUND(avg_daily_reservations, 2) AS avg_daily_reservations,
        total_visitors,
        ROUND(avg_daily_visitors, 2) AS avg_daily_visitors,
        total_usage_hours,
        utilization_rate,
        popularity_rank,
        visitor_rank,
        CASE 
            WHEN utilization_rate >= 80 THEN '高利用率'
            WHEN utilization_rate >= 50 THEN '中等利用率'
            WHEN utilization_rate >= 20 THEN '低利用率'
            ELSE '极低利用率'
        END AS utilization_level
    FROM ranked_locations
    ORDER BY total_reservations DESC;
    
END//


-- =========================================================
-- 3. 时间冲突检测（优化版）
-- =========================================================

CREATE PROCEDURE sp_check_time_conflicts_optimized(
    IN p_location_id INT,
    IN p_visit_date DATE,
    IN p_start_time TIME,
    IN p_end_time TIME,
    IN p_exclude_reservation_id INT,
    OUT p_has_conflict BOOLEAN,
    OUT p_conflict_details JSON
)
BEGIN
    /*
     * 优化的时间冲突检测
     * 使用CTE和更高效的时间范围检测
     */
    
    DECLARE v_conflict_count INT DEFAULT 0;
    
    WITH time_slots AS (
        SELECT 
            r.reservation_id,
            r.visitor_id,
            u.username,
            r.visit_time_start,
            r.visit_time_end,
            r.purpose,
            -- 计算重叠时间
            GREATEST(r.visit_time_start, p_start_time) AS overlap_start,
            LEAST(r.visit_time_end, p_end_time) AS overlap_end
        FROM Reservations r
        JOIN Users u ON r.visitor_id = u.user_id
        WHERE r.location_id = p_location_id
          AND r.visit_date = p_visit_date
          AND r.status IN ('pending', 'approved')
          AND (p_exclude_reservation_id IS NULL OR r.reservation_id != p_exclude_reservation_id)
          -- 时间范围重叠检测
          AND (
              (r.visit_time_start < p_end_time AND r.visit_time_end > p_start_time)
          )
    ),
    conflicts AS (
        SELECT 
            *,
            TIMESTAMPDIFF(MINUTE, overlap_start, overlap_end) AS overlap_minutes
        FROM time_slots
        WHERE overlap_start < overlap_end
    )
    SELECT 
        COUNT(*) INTO v_conflict_count
    FROM conflicts;
    
    -- 设置结果
    SET p_has_conflict = (v_conflict_count > 0);
    
    -- 构建冲突详情JSON
    IF v_conflict_count > 0 THEN
        SELECT JSON_ARRAYAGG(
            JSON_OBJECT(
                'reservation_id', reservation_id,
                'visitor_id', visitor_id,
                'visitor_name', username,
                'start_time', visit_time_start,
                'end_time', visit_time_end,
                'overlap_minutes', overlap_minutes,
                'purpose', purpose
            )
        ) INTO p_conflict_details
        FROM conflicts;
    ELSE
        SET p_conflict_details = JSON_ARRAY();
    END IF;
    
    -- 返回冲突列表
    SELECT 
        p_has_conflict AS has_conflict,
        v_conflict_count AS conflict_count,
        p_conflict_details AS conflicts;
    
END//


-- =========================================================
-- 4. 智能推荐时间段
-- =========================================================

CREATE PROCEDURE sp_recommend_time_slots(
    IN p_location_id INT,
    IN p_visit_date DATE,
    IN p_duration_hours INT
)
BEGIN
    /*
     * 基于现有预约，推荐可用时间段
     * 返回按推荐度排序的时间段
     */
    
    WITH RECURSIVE time_slots AS (
        -- 生成所有可能的时间段（09:00-18:00，每小时一个）
        SELECT 9 AS hour_start
        UNION ALL
        SELECT hour_start + 1
        FROM time_slots
        WHERE hour_start < 18 - p_duration_hours
    ),
    slot_availability AS (
        SELECT 
            ts.hour_start,
            TIME(CONCAT(LPAD(ts.hour_start, 2, '0'), ':00:00')) AS start_time,
            TIME(CONCAT(LPAD(ts.hour_start + p_duration_hours, 2, '0'), ':00:00')) AS end_time,
            -- 检查该时段是否有冲突
            COUNT(r.reservation_id) AS conflict_count,
            -- 计算该时段的"拥挤度"
            SUM(CASE 
                WHEN r.status IN ('pending', 'approved') 
                THEN TIMESTAMPDIFF(MINUTE, 
                    GREATEST(r.visit_time_start, TIME(CONCAT(LPAD(ts.hour_start, 2, '0'), ':00:00'))),
                    LEAST(r.visit_time_end, TIME(CONCAT(LPAD(ts.hour_start + p_duration_hours, 2, '0'), ':00:00')))
                )
                ELSE 0 
            END) AS overlap_minutes
        FROM time_slots ts
        LEFT JOIN Reservations r ON 
            r.location_id = p_location_id
            AND r.visit_date = p_visit_date
            AND r.status IN ('pending', 'approved')
            AND (
                r.visit_time_start < TIME(CONCAT(LPAD(ts.hour_start + p_duration_hours, 2, '0'), ':00:00'))
                AND r.visit_time_end > TIME(CONCAT(LPAD(ts.hour_start, 2, '0'), ':00:00'))
            )
        GROUP BY ts.hour_start
    )
    SELECT 
        start_time,
        end_time,
        conflict_count,
        overlap_minutes,
        CASE 
            WHEN conflict_count = 0 THEN '完全可用'
            WHEN conflict_count = 1 THEN '可能拥挤'
            ELSE '不推荐'
        END AS recommendation,
        -- 推荐分数（越高越好）
        (100 - conflict_count * 30 - overlap_minutes / 10) AS recommendation_score
    FROM slot_availability
    WHERE conflict_count = 0  -- 只显示无冲突的时段
    ORDER BY recommendation_score DESC, start_time ASC;
    
END//


-- =========================================================
-- 5. 批量审批优化版（带并发控制）
-- =========================================================

CREATE PROCEDURE sp_batch_approve_with_lock(
    IN p_reservation_ids TEXT,
    IN p_reviewer_id INT,
    IN p_review_comment TEXT,
    OUT p_success_count INT,
    OUT p_fail_count INT
)
BEGIN
    /*
     * 带行锁的批量审批，防止并发冲突
     */
    
    DECLARE v_reservation_id INT;
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_status VARCHAR(20);
    
    -- 创建临时表存储ID列表
    DROP TEMPORARY TABLE IF EXISTS temp_reservation_ids;
    CREATE TEMPORARY TABLE temp_reservation_ids (
        id INT PRIMARY KEY
    );
    
    -- 解析逗号分隔的ID列表
    SET @sql = CONCAT('INSERT INTO temp_reservation_ids VALUES (', 
                      REPLACE(p_reservation_ids, ',', '),('), ')');
    PREPARE stmt FROM @sql;
    EXECUTE stmt;
    DEALLOCATE PREPARE stmt;
    
    SET p_success_count = 0;
    SET p_fail_count = 0;
    
    -- 游标
    BEGIN
        DECLARE cur CURSOR FOR SELECT id FROM temp_reservation_ids;
        DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;
        
        OPEN cur;
        
        read_loop: LOOP
            FETCH cur INTO v_reservation_id;
            
            IF v_done THEN
                LEAVE read_loop;
            END IF;
            
            -- 开始事务并加锁
            START TRANSACTION;
            
            -- 使用FOR UPDATE加行锁
            SELECT status INTO v_status
            FROM Reservations
            WHERE reservation_id = v_reservation_id
            FOR UPDATE;
            
            -- 检查状态
            IF v_status = 'pending' THEN
                -- 更新状态
                UPDATE Reservations
                SET status = 'approved',
                    reviewer_id = p_reviewer_id,
                    review_time = NOW(),
                    review_comment = p_review_comment
                WHERE reservation_id = v_reservation_id;
                
                COMMIT;
                SET p_success_count = p_success_count + 1;
            ELSE
                ROLLBACK;
                SET p_fail_count = p_fail_count + 1;
            END IF;
            
        END LOOP;
        
        CLOSE cur;
    END;
    
    DROP TEMPORARY TABLE temp_reservation_ids;
    
    -- 记录审计日志
    INSERT INTO AuditLogs (reservation_id, operator_id, action, new_status, details)
    VALUES (NULL, p_reviewer_id, 'batch_approve', 'approved', 
            CONCAT('批量审批: 成功', p_success_count, '个，失败', p_fail_count, '个'));
    
END//


-- =========================================================
-- 6. 预约趋势预测（基于历史数据）
-- =========================================================

CREATE PROCEDURE sp_predict_reservation_trend(
    IN p_location_id INT,
    IN p_weeks_ahead INT
)
BEGIN
    /*
     * 基于历史数据预测未来预约趋势
     * 使用简单移动平均法
     */
    
    WITH weekly_stats AS (
        SELECT 
            YEARWEEK(visit_date) AS year_week,
            COUNT(*) AS reservation_count,
            AVG(visitor_count) AS avg_visitors
        FROM Reservations
        WHERE location_id = p_location_id
          AND status IN ('approved', 'completed')
          AND visit_date >= DATE_SUB(CURDATE(), INTERVAL 12 WEEK)
        GROUP BY YEARWEEK(visit_date)
    ),
    trend_analysis AS (
        SELECT 
            year_week,
            reservation_count,
            avg_visitors,
            AVG(reservation_count) OVER (
                ORDER BY year_week
                ROWS BETWEEN 3 PRECEDING AND CURRENT ROW
            ) AS moving_avg_4weeks,
            LAG(reservation_count, 1) OVER (ORDER BY year_week) AS last_week,
            LAG(reservation_count, 4) OVER (ORDER BY year_week) AS last_4weeks
        FROM weekly_stats
    )
    SELECT 
        year_week,
        reservation_count AS actual_count,
        ROUND(moving_avg_4weeks, 2) AS predicted_count,
        ROUND(avg_visitors, 2) AS avg_visitors,
        ROUND(((reservation_count - last_week) / NULLIF(last_week, 0)) * 100, 2) AS week_over_week_growth,
        ROUND(((reservation_count - last_4weeks) / NULLIF(last_4weeks, 0)) * 100, 2) AS month_over_month_growth,
        CASE 
            WHEN reservation_count > moving_avg_4weeks * 1.2 THEN '增长趋势'
            WHEN reservation_count < moving_avg_4weeks * 0.8 THEN '下降趋势'
            ELSE '稳定'
        END AS trend
    FROM trend_analysis
    ORDER BY year_week DESC;
    
END//


DELIMITER ;

-- =========================================================
-- 验证存储过程创建
-- =========================================================

SHOW PROCEDURE STATUS WHERE Db = 'visitor_management';

SELECT '✅ 高级存储过程创建成功！' AS Status;
SELECT '🚀 使用CTE、窗口函数和递归查询提升性能' AS Info;

-- =========================================================
-- 使用示例
-- =========================================================

/*
-- 1. 分析访客活跃度
CALL sp_analyze_visitor_activity('2025-01-01', '2025-12-31');

-- 2. 分析地点利用率
CALL sp_analyze_location_utilization(2025, 11);

-- 3. 检测时间冲突
CALL sp_check_time_conflicts_optimized(1, '2025-11-10', '14:00:00', '16:00:00', NULL, @has_conflict, @details);
SELECT @has_conflict, @details;

-- 4. 推荐可用时间段
CALL sp_recommend_time_slots(1, '2025-11-10', 2);

-- 5. 批量审批（带锁）
CALL sp_batch_approve_with_lock('1,2,3,4,5', 2, '批准', @success, @fail);
SELECT @success AS success_count, @fail AS fail_count;

-- 6. 预测预约趋势
CALL sp_predict_reservation_trend(1, 4);
*/

-- =========================================================

