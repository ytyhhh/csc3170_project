-- =========================================================
-- CUHK(SZ) Visitor Management System - Data Analytics and Prediction
-- Version: 2.1
-- Date: 2025-11-07
-- Purpose: Implement trend prediction, traffic analysis, and popular recommendations
-- =========================================================

USE visitor_management;

DELIMITER //

-- =========================================================
-- 1. Visitor Traffic Prediction (Time Series Analysis Based on Historical Data)
-- =========================================================

CREATE PROCEDURE sp_predict_visitor_traffic(
    IN p_days_ahead INT,
    IN p_location_id INT
)
BEGIN
    /*
     * Visitor Traffic Prediction Algorithm v2.0
     * Method: Holt's Linear Trend Method
     * A double exponential smoothing method that captures both level and trend
     * 
     * Parameters:
     * - α (alpha) = 0.3: Level smoothing parameter, controls response to latest observations
     * - β (beta) = 0.1: Trend smoothing parameter, controls response to trend changes
     * 
     * Input: Days ahead to predict, Location ID (NULL for all)
     * Output: Predicted traffic for next N weekends
     */
    
    DECLARE alpha DECIMAL(3,2) DEFAULT 0.3;  -- Level smoothing parameter
    DECLARE beta DECIMAL(3,2) DEFAULT 0.1;   -- Trend smoothing parameter
    
    WITH historical_data AS (
        -- Get historical weekend data (past 12 weeks)
        SELECT 
            visit_date,
            l.location_id,
            l.location_name,
            SUM(r.visitor_count) AS visitor_count,
            DAYOFWEEK(visit_date) AS day_of_week,
            ROW_NUMBER() OVER (
                PARTITION BY l.location_id, DAYOFWEEK(visit_date) 
                ORDER BY visit_date
            ) AS time_index
        FROM Reservations r
        JOIN Locations l ON r.location_id = l.location_id
        WHERE r.status IN ('approved', 'completed')
          AND visit_date >= DATE_SUB(CURDATE(), INTERVAL 84 DAY)
          AND DAYOFWEEK(visit_date) IN (1, 7)  -- Weekends only
          AND (p_location_id IS NULL OR l.location_id = p_location_id)
        GROUP BY visit_date, l.location_id, l.location_name
        HAVING visitor_count > 0
    ),
    exponential_smoothing AS (
        -- Holt's Linear Trend calculation
        -- Level: L_t = α * Y_t + (1-α) * (L_{t-1} + b_{t-1})
        -- Trend: b_t = β * (L_t - L_{t-1}) + (1-β) * b_{t-1}
        SELECT 
            h1.location_id,
            h1.location_name,
            h1.visit_date,
            h1.visitor_count AS actual_value,
            h1.day_of_week,
            h1.time_index,
            -- Calculate level component (Level)
            CASE 
                WHEN h1.time_index = 1 THEN h1.visitor_count
                ELSE (
                    SELECT 
                        alpha * h1.visitor_count + 
                        (1 - alpha) * (
                            h2.visitor_count + 
                            COALESCE(
                                (SELECT (h3.visitor_count - h4.visitor_count) 
                                 FROM historical_data h3
                                 JOIN historical_data h4 
                                   ON h3.location_id = h4.location_id 
                                   AND h3.day_of_week = h4.day_of_week
                                   AND h3.time_index = h4.time_index + 1
                                 WHERE h3.location_id = h1.location_id
                                   AND h3.day_of_week = h1.day_of_week
                                   AND h3.time_index = h1.time_index - 1
                                 LIMIT 1
                                ), 
                                0
                            )
                        )
                    FROM historical_data h2
                    WHERE h2.location_id = h1.location_id
                      AND h2.day_of_week = h1.day_of_week
                      AND h2.time_index = h1.time_index - 1
                )
            END AS level_component,
            -- 计算趋势分量（Trend）
            CASE 
                WHEN h1.time_index <= 2 THEN 0
                ELSE (
                    SELECT 
                        beta * (h1.visitor_count - h2.visitor_count) +
                        (1 - beta) * COALESCE(
                            (SELECT h3.visitor_count - h4.visitor_count
                             FROM historical_data h3
                             JOIN historical_data h4 
                               ON h3.location_id = h4.location_id 
                               AND h3.day_of_week = h4.day_of_week
                               AND h3.time_index = h4.time_index + 1
                             WHERE h3.location_id = h1.location_id
                               AND h3.day_of_week = h1.day_of_week
                               AND h3.time_index = h1.time_index - 1
                             LIMIT 1
                            ),
                            0
                        )
                    FROM historical_data h2
                    WHERE h2.location_id = h1.location_id
                      AND h2.day_of_week = h1.day_of_week
                      AND h2.time_index = h1.time_index - 1
                )
            END AS trend_component
        FROM historical_data h1
    ),
    latest_components AS (
        -- 获取每个地点+星期组合的最新水平和趋势
        SELECT 
            location_id,
            location_name,
            day_of_week,
            actual_value,
            level_component,
            trend_component,
            time_index,
            -- 计算加权平均（最近的数据权重更高）
            AVG(level_component) OVER (
                PARTITION BY location_id, day_of_week
                ORDER BY time_index DESC
                ROWS BETWEEN CURRENT ROW AND 2 FOLLOWING
            ) AS smoothed_level,
            AVG(trend_component) OVER (
                PARTITION BY location_id, day_of_week
                ORDER BY time_index DESC
                ROWS BETWEEN CURRENT ROW AND 2 FOLLOWING
            ) AS smoothed_trend
        FROM exponential_smoothing
        WHERE time_index >= (
            SELECT MAX(time_index) - 2
            FROM exponential_smoothing es2
            WHERE es2.location_id = exponential_smoothing.location_id
              AND es2.day_of_week = exponential_smoothing.day_of_week
        )
    ),
    final_params AS (
        -- 每个地点+星期的最终预测参数
        SELECT 
            location_id,
            location_name,
            day_of_week,
            MAX(smoothed_level) AS final_level,
            MAX(smoothed_trend) AS final_trend,
            AVG(actual_value) AS avg_value,
            STDDEV(actual_value) AS std_value
        FROM latest_components
        GROUP BY location_id, location_name, day_of_week
    ),
    future_dates AS (
        -- 生成未来30天的日期序列
        SELECT DATE_ADD(CURDATE(), INTERVAL seq DAY) AS future_date
        FROM (
            SELECT 1 AS seq UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL 
            SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6 UNION ALL SELECT 7 UNION ALL
            SELECT 8 UNION ALL SELECT 9 UNION ALL SELECT 10 UNION ALL SELECT 11 UNION ALL
            SELECT 12 UNION ALL SELECT 13 UNION ALL SELECT 14 UNION ALL SELECT 15 UNION ALL
            SELECT 16 UNION ALL SELECT 17 UNION ALL SELECT 18 UNION ALL SELECT 19 UNION ALL
            SELECT 20 UNION ALL SELECT 21 UNION ALL SELECT 22 UNION ALL SELECT 23 UNION ALL
            SELECT 24 UNION ALL SELECT 25 UNION ALL SELECT 26 UNION ALL SELECT 27 UNION ALL
            SELECT 28 UNION ALL SELECT 29 UNION ALL SELECT 30
        ) dates
    ),
    weekend_dates AS (
        -- 只保留周六日
        SELECT 
            future_date,
            DAYOFWEEK(future_date) AS day_of_week,
            ROW_NUMBER() OVER (ORDER BY future_date) AS weekend_seq,
            ROW_NUMBER() OVER (PARTITION BY DAYOFWEEK(future_date) ORDER BY future_date) AS steps_ahead
        FROM future_dates
        WHERE DAYOFWEEK(future_date) IN (1, 7)
    ),
    predictions AS (
        -- 使用霍尔特模型预测
        -- Forecast: F_{t+h} = L_t + h * b_t
        SELECT 
            fp.location_id,
            fp.location_name,
            wd.future_date AS predicted_date,
            wd.day_of_week,
            wd.steps_ahead,
            -- 霍尔特预测公式
            GREATEST(
                fp.final_level + (wd.steps_ahead * fp.final_trend),
                fp.avg_value * 0.5  -- 下限：历史平均的50%
            ) AS predicted_visitors,
            fp.final_trend,
            fp.std_value
        FROM weekend_dates wd
        CROSS JOIN final_params fp
        WHERE wd.weekend_seq <= p_days_ahead
          AND wd.day_of_week = fp.day_of_week
    )
    -- 返回最终预测结果
    SELECT 
        IF(p_location_id IS NULL, NULL, MAX(location_id)) AS location_id,
        IF(p_location_id IS NULL, '全部地点', MAX(location_name)) AS location_name,
        predicted_date,
        MAX(DAYNAME(predicted_date)) AS weekday,
        ROUND(SUM(predicted_visitors)) AS predicted_visitors,
        CASE 
            WHEN AVG(final_trend) > 2 THEN '强劲上升'
            WHEN AVG(final_trend) > 0.5 THEN '上升趋势'
            WHEN AVG(final_trend) < -2 THEN '明显下降'
            WHEN AVG(final_trend) < -0.5 THEN '下降趋势'
            ELSE '稳定'
        END AS trend,
        ROUND(AVG(final_trend) * 100 / NULLIF(SUM(predicted_visitors), 0), 1) AS growth_rate
    FROM predictions
    GROUP BY 
        predicted_date,
        IF(p_location_id IS NULL, 0, location_id)
    ORDER BY predicted_date;
    
END//


-- =========================================================
-- 2. Location Usage Trend Analysis (In-depth Analysis)
-- =========================================================

CREATE PROCEDURE sp_analyze_location_trends(
    IN p_location_id INT,
    IN p_period_days INT
)
BEGIN
    /*
     * 地点使用趋势深度分析
     * 包含：使用率变化、高峰时段、访客偏好、预约模式
     */
    
    WITH daily_usage AS (
        SELECT 
            visit_date,
            DATE_FORMAT(visit_date, '%Y-%W') AS year_week,
            COUNT(*) AS daily_reservations,
            SUM(visitor_count) AS daily_visitors,
            AVG(TIMESTAMPDIFF(HOUR, visit_time_start, visit_time_end)) AS avg_duration
        FROM Reservations
        WHERE location_id = p_location_id
          AND status IN ('approved', 'completed')
          AND visit_date >= DATE_SUB(CURDATE(), INTERVAL p_period_days DAY)
        GROUP BY visit_date, year_week
    ),
    weekly_stats AS (
        SELECT 
            year_week,
            AVG(daily_reservations) AS avg_weekly_reservations,
            AVG(daily_visitors) AS avg_weekly_visitors,
            AVG(avg_duration) AS avg_weekly_duration
        FROM daily_usage
        GROUP BY year_week
    ),
    time_distribution AS (
        SELECT 
            HOUR(visit_time_start) AS hour_slot,
            COUNT(*) AS reservation_count,
            AVG(visitor_count) AS avg_visitors_per_slot
        FROM Reservations
        WHERE location_id = p_location_id
          AND status IN ('approved', 'completed')
          AND visit_date >= DATE_SUB(CURDATE(), INTERVAL p_period_days DAY)
        GROUP BY hour_slot
    )
    -- 返回综合分析结果
    SELECT 
        l.location_name,
        l.capacity,
        -- 使用率趋势
        (SELECT COUNT(*) FROM daily_usage) AS total_days_analyzed,
        (SELECT AVG(daily_reservations) FROM daily_usage) AS avg_daily_reservations,
        (SELECT AVG(daily_visitors) FROM daily_usage) AS avg_daily_visitors,
        (SELECT AVG(avg_duration) FROM daily_usage) AS avg_visit_duration,
        -- 趋势判断
        CASE 
            WHEN (SELECT AVG(daily_reservations) FROM daily_usage WHERE visit_date >= DATE_SUB(CURDATE(), INTERVAL 14 DAY)) >
                 (SELECT AVG(daily_reservations) FROM daily_usage WHERE visit_date < DATE_SUB(CURDATE(), INTERVAL 14 DAY)) * 1.1
            THEN '增长趋势'
            WHEN (SELECT AVG(daily_reservations) FROM daily_usage WHERE visit_date >= DATE_SUB(CURDATE(), INTERVAL 14 DAY)) <
                 (SELECT AVG(daily_reservations) FROM daily_usage WHERE visit_date < DATE_SUB(CURDATE(), INTERVAL 14 DAY)) * 0.9
            THEN '下降趋势'
            ELSE '稳定'
        END AS trend_status,
        -- 高峰时段
        (SELECT CONCAT(hour_slot, ':00-', hour_slot+1, ':00') 
         FROM time_distribution 
         ORDER BY reservation_count DESC 
         LIMIT 1) AS peak_hour,
        (SELECT MAX(reservation_count) FROM time_distribution) AS peak_hour_reservations
    FROM Locations l
    WHERE l.location_id = p_location_id;
    
    -- 返回详细的周趋势
    SELECT 
        year_week AS week,
        ROUND(avg_weekly_reservations, 1) AS avg_reservations,
        ROUND(avg_weekly_visitors, 1) AS avg_visitors,
        ROUND(avg_weekly_duration, 2) AS avg_hours,
        LAG(avg_weekly_reservations) OVER (ORDER BY year_week) AS prev_week_reservations,
        ROUND(
            (avg_weekly_reservations - LAG(avg_weekly_reservations) OVER (ORDER BY year_week)) / 
            NULLIF(LAG(avg_weekly_reservations) OVER (ORDER BY year_week), 0) * 100, 
        1) AS week_over_week_growth
    FROM weekly_stats
    ORDER BY year_week DESC
    LIMIT 12;
    
    -- 返回时间分布
    SELECT 
        CONCAT(hour_slot, ':00-', hour_slot+1, ':00') AS time_slot,
        reservation_count,
        ROUND(avg_visitors_per_slot, 1) AS avg_visitors,
        ROUND(reservation_count * 100.0 / (SELECT SUM(reservation_count) FROM time_distribution), 1) AS percentage
    FROM time_distribution
    ORDER BY hour_slot;
    
END//


-- =========================================================
-- 3. Popular Location Recommendation Algorithm
-- =========================================================

CREATE PROCEDURE sp_recommend_popular_locations(
    IN p_user_id INT,
    IN p_limit INT
)
BEGIN
    /*
     * 热门地点推荐算法
     * 综合考虑：
     * 1. 全局热度（预约次数、访客数）
     * 2. 用户偏好（历史预约记录）
     * 3. 时间因素（近期热度权重更高）
     * 4. 可用性
     */
    
    WITH location_popularity AS (
        -- 计算地点全局热度
        SELECT 
            l.location_id,
            l.location_name,
            l.location_name_en,
            l.building,
            l.building_en,
            l.capacity,
            l.is_available,
            COUNT(DISTINCT r.reservation_id) AS total_reservations,
            SUM(r.visitor_count) AS total_visitors,
            -- 加权评分：近30天权重3，31-60天权重2，60-90天权重1
            SUM(CASE 
                WHEN r.visit_date >= DATE_SUB(CURDATE(), INTERVAL 30 DAY) THEN 3
                WHEN r.visit_date >= DATE_SUB(CURDATE(), INTERVAL 60 DAY) THEN 2
                ELSE 1
            END) AS weighted_score,
            AVG(r.visitor_count) AS avg_visitors_per_booking
        FROM Locations l
        LEFT JOIN Reservations r ON l.location_id = r.location_id
            AND r.status IN ('approved', 'completed')
            AND r.visit_date >= DATE_SUB(CURDATE(), INTERVAL 90 DAY)
        WHERE l.is_available = TRUE
        GROUP BY l.location_id, l.location_name, l.location_name_en, l.building, l.building_en, l.capacity, l.is_available
    ),
    user_preferences AS (
        -- 用户历史偏好
        SELECT 
            location_id,
            COUNT(*) AS user_bookings,
            MAX(visit_date) AS last_visit
        FROM Reservations
        WHERE visitor_id = p_user_id
          AND status IN ('approved', 'completed')
        GROUP BY location_id
    ),
    recommendations AS (
        -- 综合推荐评分
        SELECT 
            p.location_id,
            p.location_name,
            p.location_name_en,
            p.building,
            p.building_en,
            p.capacity,
            p.total_reservations,
            p.total_visitors,
            p.weighted_score,
            COALESCE(u.user_bookings, 0) AS user_visits,
            COALESCE(u.last_visit, '2000-01-01') AS last_user_visit,
            -- 推荐评分算法
            (
                p.weighted_score * 0.5 +                    -- 全局热度权重50%
                COALESCE(u.user_bookings * 20, 0) +         -- 用户偏好权重
                (p.total_visitors / p.capacity) * 10        -- 相对热度
            ) AS recommendation_score
        FROM location_popularity p
        LEFT JOIN user_preferences u ON p.location_id = u.location_id
    )
    SELECT 
        location_id,
        location_name,
        location_name_en,
        building,
        building_en,
        capacity,
        total_reservations,
        total_visitors,
        user_visits,
        ROUND(recommendation_score, 2) AS score,
        CASE 
            WHEN user_visits > 0 THEN '您曾访问过'
            WHEN total_reservations > 50 THEN '热门地点'
            WHEN weighted_score > 100 THEN '最近热门'
            ELSE '推荐地点'
        END AS recommendation_reason,
        CASE 
            WHEN recommendation_score >= 100 THEN '强烈推荐'
            WHEN recommendation_score >= 50 THEN '推荐'
            ELSE '可选'
        END AS recommendation_level
    FROM recommendations
    ORDER BY recommendation_score DESC
    LIMIT p_limit;
    
END//


-- =========================================================
-- 4. Visitor Behavior Analysis (For Personalized Recommendations)
-- =========================================================

CREATE PROCEDURE sp_analyze_visitor_behavior(
    IN p_user_id INT
)
BEGIN
    /*
     * 分析用户行为模式
     * 输出：偏好时段、地点偏好、预约习惯
     */
    
    WITH user_history AS (
        SELECT 
            r.reservation_id,
            r.location_id,
            l.location_name,
            l.building,
            r.visit_date,
            r.visit_time_start,
            r.visit_time_end,
            r.visitor_count,
            HOUR(r.visit_time_start) AS start_hour,
            DAYOFWEEK(r.visit_date) AS day_of_week,
            TIMESTAMPDIFF(HOUR, r.visit_time_start, r.visit_time_end) AS duration_hours
        FROM Reservations r
        JOIN Locations l ON r.location_id = l.location_id
        WHERE r.visitor_id = p_user_id
          AND r.status IN ('approved', 'completed')
    )
    SELECT 
        -- 基本统计
        COUNT(*) AS total_visits,
        COUNT(DISTINCT location_id) AS unique_locations,
        AVG(visitor_count) AS avg_group_size,
        AVG(duration_hours) AS avg_duration,
        
        -- 偏好时段
        (SELECT CONCAT(start_hour, ':00') 
         FROM user_history 
         GROUP BY start_hour 
         ORDER BY COUNT(*) DESC 
         LIMIT 1) AS preferred_start_time,
        
        -- 偏好星期
        (SELECT DAYNAME(visit_date)
         FROM user_history 
         GROUP BY day_of_week 
         ORDER BY COUNT(*) DESC 
         LIMIT 1) AS preferred_weekday,
        
        -- 最喜欢的地点
        (SELECT location_name 
         FROM user_history 
         GROUP BY location_id, location_name
         ORDER BY COUNT(*) DESC 
         LIMIT 1) AS favorite_location,
        
        -- 最近一次访问
        MAX(visit_date) AS last_visit_date,
        
        -- 预约频率
        CASE 
            WHEN COUNT(*) >= 10 THEN '活跃用户'
            WHEN COUNT(*) >= 5 THEN '常规用户'
            ELSE '新用户'
        END AS user_category
    FROM user_history;
    
END//


-- =========================================================
-- 5. Real-time Popularity Ranking
-- =========================================================

CREATE PROCEDURE sp_get_realtime_hotspots(
    IN p_time_window_days INT
)
BEGIN
    /*
     * 实时热度排行榜
     * 展示最近N天最热门的地点
     */
    
    SELECT 
        l.location_id,
        l.location_name,
        l.location_name_en,
        l.building,
        l.building_en,
        l.is_available,
        COUNT(DISTINCT r.reservation_id) AS recent_bookings,
        SUM(r.visitor_count) AS recent_visitors,
        COUNT(DISTINCT r.visitor_id) AS unique_visitors,
        ROUND(COUNT(*) * 100.0 / 
            (SELECT COUNT(*) FROM Reservations 
             WHERE visit_date >= DATE_SUB(CURDATE(), INTERVAL p_time_window_days DAY)
               AND status IN ('approved', 'completed')), 
        2) AS market_share,
        CASE 
            WHEN COUNT(*) >= 20 THEN '超级热门'
            WHEN COUNT(*) >= 10 THEN '很热门'
            WHEN COUNT(*) >= 5 THEN '热门'
            ELSE '普通'
        END AS hotness_level,
        RANK() OVER (ORDER BY COUNT(*) DESC) AS ranking
    FROM Locations l
    LEFT JOIN Reservations r ON l.location_id = r.location_id
        AND r.visit_date >= DATE_SUB(CURDATE(), INTERVAL p_time_window_days DAY)
        AND r.status IN ('approved', 'completed')
    GROUP BY l.location_id, l.location_name, l.location_name_en, l.building, l.building_en, l.is_available
    HAVING recent_bookings > 0
    ORDER BY recent_bookings DESC, recent_visitors DESC
    LIMIT 10;
    
END//


DELIMITER ;

-- =========================================================
-- Create Analysis Views
-- =========================================================

-- Real-time popularity view
CREATE OR REPLACE VIEW v_location_hotness AS
SELECT 
    l.location_id,
    l.location_name,
    l.building,
    l.is_available,
    -- Last 7 days data
    COUNT(DISTINCT CASE 
        WHEN r.visit_date >= DATE_SUB(CURDATE(), INTERVAL 7 DAY) 
        THEN r.reservation_id 
    END) AS bookings_last_7days,
    -- Last 30 days data
    COUNT(DISTINCT CASE 
        WHEN r.visit_date >= DATE_SUB(CURDATE(), INTERVAL 30 DAY) 
        THEN r.reservation_id 
    END) AS bookings_last_30days,
    -- Hotness score
    (COUNT(DISTINCT CASE 
        WHEN r.visit_date >= DATE_SUB(CURDATE(), INTERVAL 7 DAY) 
        THEN r.reservation_id 
    END) * 4 +
    COUNT(DISTINCT CASE 
        WHEN r.visit_date >= DATE_SUB(CURDATE(), INTERVAL 30 DAY) 
        THEN r.reservation_id 
    END)) AS hotness_score,
    -- Ranking
    RANK() OVER (ORDER BY 
        COUNT(DISTINCT CASE 
            WHEN r.visit_date >= DATE_SUB(CURDATE(), INTERVAL 7 DAY) 
            THEN r.reservation_id 
        END) DESC
    ) AS ranking
FROM Locations l
LEFT JOIN Reservations r ON l.location_id = r.location_id
    AND r.status IN ('approved', 'completed')
    AND r.visit_date >= DATE_SUB(CURDATE(), INTERVAL 30 DAY)
GROUP BY l.location_id, l.location_name, l.building, l.is_available;


-- =========================================================
-- Verify Creation Results
-- =========================================================

-- View newly created stored procedures
SELECT ROUTINE_NAME, CREATED 
FROM INFORMATION_SCHEMA.ROUTINES 
WHERE ROUTINE_SCHEMA = 'visitor_management' 
  AND ROUTINE_NAME LIKE 'sp_%predict%' 
   OR ROUTINE_NAME LIKE 'sp_%recommend%'
   OR ROUTINE_NAME LIKE 'sp_%analyze%';

SELECT '✅ Data analysis and prediction system created successfully!' AS Status;
SELECT '📊 5 new analytical stored procedures added' AS Info;
SELECT '🔥 Hotness analysis view added' AS Feature;

-- =========================================================
-- Usage Examples
-- =========================================================

/*
-- 1. Predict visitor traffic for next 7 days
CALL sp_predict_visitor_traffic(7, NULL);  -- All locations
CALL sp_predict_visitor_traffic(7, 1);     -- Specific location

-- 2. Analyze location usage trends (past 90 days)
CALL sp_analyze_location_trends(1, 90);

-- 3. Recommend popular locations for user
CALL sp_recommend_popular_locations(1, 5);

-- 4. Analyze user behavior
CALL sp_analyze_visitor_behavior(1);

-- 5. View real-time popularity ranking
CALL sp_get_realtime_hotspots(7);

-- 6. Query hotness view
SELECT * FROM v_location_hotness ORDER BY hotness_score DESC;
*/

-- =========================================================

