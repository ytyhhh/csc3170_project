-- =========================================================
-- CUHK(SZ) 访客管理系统 - 复杂查询示例
-- 版本: 1.0
-- 日期: 2025-10-30
-- 用途：展示数据库高级查询能力，用于报告和演示
-- =========================================================

USE visitor_management;

-- =========================================================
-- 查询分类：
-- 1. 多表连接查询
-- 2. 子查询
-- 3. 聚合函数和分组
-- 4. 窗口函数
-- 5. 时间序列分析
-- 6. 复杂业务逻辑
-- =========================================================


-- =========================================================
-- 第一部分：多表连接查询
-- =========================================================

-- 查询1：获取预约的完整信息（5表连接）
-- 展示：JOIN, LEFT JOIN, 多表关联
SELECT 
    r.reservation_id,
    u.username AS visitor_name,
    u.email,
    u.phone,
    u.affiliation AS visitor_type,
    l.location_name,
    l.building,
    r.visit_date,
    CONCAT(r.visit_time_start, ' - ', r.visit_time_end) AS time_slot,
    r.purpose,
    r.status AS reservation_status,
    COALESCE(reviewer.username, 'N/A') AS reviewer_name,
    c.status AS checkin_status,
    c.checkin_time,
    CASE 
        WHEN r.status = 'completed' AND c.checkout_time IS NOT NULL 
            THEN TIMESTAMPDIFF(MINUTE, c.checkin_time, c.checkout_time)
        ELSE NULL
    END AS visit_duration_minutes
FROM Reservations r
INNER JOIN Users u ON r.visitor_id = u.user_id
INNER JOIN Locations l ON r.location_id = l.location_id
LEFT JOIN Users reviewer ON r.reviewer_id = reviewer.user_id
LEFT JOIN CheckIns c ON r.reservation_id = c.reservation_id
WHERE r.visit_date >= CURDATE() - INTERVAL 7 DAY
ORDER BY r.visit_date DESC, r.visit_time_start;


-- =========================================================
-- 第二部分：子查询示例
-- =========================================================

-- 查询2：找出预约次数超过平均值的活跃访客
-- 展示：子查询，聚合函数
SELECT 
    u.user_id,
    u.username,
    u.email,
    u.affiliation,
    COUNT(r.reservation_id) AS total_reservations,
    ROUND(AVG(total_reservations_avg), 2) AS avg_reservations
FROM Users u
JOIN Reservations r ON u.user_id = r.visitor_id
CROSS JOIN (
    SELECT AVG(reservation_count) AS total_reservations_avg
    FROM (
        SELECT visitor_id, COUNT(*) AS reservation_count
        FROM Reservations
        GROUP BY visitor_id
    ) AS user_counts
) AS avg_calc
WHERE u.role = 'visitor'
GROUP BY u.user_id, u.username, u.email, u.affiliation
HAVING COUNT(r.reservation_id) > (
    SELECT AVG(reservation_count)
    FROM (
        SELECT visitor_id, COUNT(*) AS reservation_count
        FROM Reservations
        GROUP BY visitor_id
    ) AS subquery
)
ORDER BY total_reservations DESC;


-- 查询3：找出从未被预约的地点
-- 展示：NOT EXISTS，相关子查询
SELECT 
    l.location_id,
    l.location_name,
    l.building,
    l.capacity,
    l.is_available
FROM Locations l
WHERE NOT EXISTS (
    SELECT 1
    FROM Reservations r
    WHERE r.location_id = l.location_id
)
AND l.is_available = TRUE;


-- 查询4：查找每个地点最受欢迎的访问目的
-- 展示：相关子查询，GROUP BY
SELECT 
    l.location_name,
    l.building,
    (
        SELECT r.purpose
        FROM Reservations r
        WHERE r.location_id = l.location_id
        GROUP BY r.purpose
        ORDER BY COUNT(*) DESC
        LIMIT 1
    ) AS most_common_purpose,
    (
        SELECT COUNT(*)
        FROM Reservations r
        WHERE r.location_id = l.location_id
          AND r.purpose = (
              SELECT r2.purpose
              FROM Reservations r2
              WHERE r2.location_id = l.location_id
              GROUP BY r2.purpose
              ORDER BY COUNT(*) DESC
              LIMIT 1
          )
    ) AS purpose_count
FROM Locations l
WHERE EXISTS (
    SELECT 1 FROM Reservations r WHERE r.location_id = l.location_id
);


-- =========================================================
-- 第三部分：聚合与分组查询
-- =========================================================

-- 查询5：按月份统计访客流量趋势
-- 展示：DATE_FORMAT, GROUP BY, 聚合函数
SELECT 
    DATE_FORMAT(visit_date, '%Y-%m') AS year_month,
    COUNT(*) AS total_reservations,
    COUNT(DISTINCT visitor_id) AS unique_visitors,
    SUM(CASE WHEN status = 'approved' THEN 1 ELSE 0 END) AS approved,
    SUM(CASE WHEN status = 'completed' THEN 1 ELSE 0 END) AS completed,
    SUM(CASE WHEN status = 'denied' THEN 1 ELSE 0 END) AS denied,
    ROUND(SUM(CASE WHEN status = 'approved' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS approval_rate,
    ROUND(SUM(CASE WHEN status = 'completed' THEN 1 ELSE 0 END) * 100.0 / 
          NULLIF(SUM(CASE WHEN status = 'approved' THEN 1 ELSE 0 END), 0), 2) AS completion_rate
FROM Reservations
WHERE visit_date >= DATE_SUB(CURDATE(), INTERVAL 12 MONTH)
GROUP BY DATE_FORMAT(visit_date, '%Y-%m')
ORDER BY year_month DESC;


-- 查询6：按访客类型分析预约行为
-- 展示：ROLLUP, 小计和总计
SELECT 
    COALESCE(u.affiliation, '总计') AS visitor_type,
    COUNT(r.reservation_id) AS total_reservations,
    ROUND(AVG(TIMESTAMPDIFF(HOUR, r.created_at, r.review_time)), 2) AS avg_review_hours,
    SUM(CASE WHEN r.status = 'approved' THEN 1 ELSE 0 END) AS approved_count,
    SUM(CASE WHEN r.status = 'denied' THEN 1 ELSE 0 END) AS denied_count,
    ROUND(SUM(CASE WHEN r.status = 'approved' THEN 1 ELSE 0 END) * 100.0 / COUNT(r.reservation_id), 2) AS approval_rate
FROM Reservations r
JOIN Users u ON r.visitor_id = u.user_id
GROUP BY u.affiliation WITH ROLLUP
ORDER BY total_reservations DESC;


-- 查询7：地点使用率热力图数据（按星期和时间段）
-- 展示：复杂的CASE WHEN，时间处理
SELECT 
    l.location_name,
    DAYNAME(r.visit_date) AS day_of_week,
    CASE 
        WHEN HOUR(r.visit_time_start) BETWEEN 8 AND 10 THEN '08:00-10:00'
        WHEN HOUR(r.visit_time_start) BETWEEN 10 AND 12 THEN '10:00-12:00'
        WHEN HOUR(r.visit_time_start) BETWEEN 12 AND 14 THEN '12:00-14:00'
        WHEN HOUR(r.visit_time_start) BETWEEN 14 AND 16 THEN '14:00-16:00'
        WHEN HOUR(r.visit_time_start) BETWEEN 16 AND 18 THEN '16:00-18:00'
        ELSE '其他'
    END AS time_slot,
    COUNT(*) AS reservation_count,
    ROUND(COUNT(*) * 100.0 / l.capacity, 2) AS utilization_percent
FROM Reservations r
JOIN Locations l ON r.location_id = l.location_id
WHERE r.status IN ('approved', 'completed')
  AND r.visit_date >= CURDATE() - INTERVAL 30 DAY
GROUP BY l.location_name, DAYNAME(r.visit_date), time_slot
ORDER BY l.location_name, 
         FIELD(DAYNAME(r.visit_date), 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'),
         time_slot;


-- =========================================================
-- 第四部分：窗口函数（高级分析）
-- =========================================================

-- 查询8：计算每个地点的预约数排名和累计占比
-- 展示：RANK(), SUM() OVER(), 窗口函数
SELECT 
    l.location_name,
    l.building,
    COUNT(r.reservation_id) AS total_reservations,
    RANK() OVER (ORDER BY COUNT(r.reservation_id) DESC) AS popularity_rank,
    ROUND(COUNT(r.reservation_id) * 100.0 / SUM(COUNT(r.reservation_id)) OVER (), 2) AS percentage_of_total,
    ROUND(SUM(COUNT(r.reservation_id)) OVER (ORDER BY COUNT(r.reservation_id) DESC 
          ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) * 100.0 / 
          SUM(COUNT(r.reservation_id)) OVER (), 2) AS cumulative_percentage
FROM Locations l
LEFT JOIN Reservations r ON l.location_id = r.location_id
GROUP BY l.location_id, l.location_name, l.building
ORDER BY total_reservations DESC;


-- 查询9：计算每个访客的预约趋势（移动平均）
-- 展示：ROW_NUMBER(), LAG(), 窗口函数
WITH visitor_reservations AS (
    SELECT 
        r.visitor_id,
        u.username,
        r.visit_date,
        r.reservation_id,
        ROW_NUMBER() OVER (PARTITION BY r.visitor_id ORDER BY r.visit_date) AS reservation_number,
        LAG(r.visit_date) OVER (PARTITION BY r.visitor_id ORDER BY r.visit_date) AS previous_visit_date,
        DATEDIFF(r.visit_date, LAG(r.visit_date) OVER (PARTITION BY r.visitor_id ORDER BY r.visit_date)) AS days_since_last_visit
    FROM Reservations r
    JOIN Users u ON r.visitor_id = u.user_id
    WHERE r.status IN ('approved', 'completed')
)
SELECT 
    visitor_id,
    username,
    COUNT(*) AS total_visits,
    ROUND(AVG(days_since_last_visit), 1) AS avg_days_between_visits,
    MIN(visit_date) AS first_visit,
    MAX(visit_date) AS last_visit
FROM visitor_reservations
GROUP BY visitor_id, username
HAVING COUNT(*) >= 2
ORDER BY total_visits DESC;


-- 查询10：管理员审批效率对比（带排名）
-- 展示：DENSE_RANK(), 多个窗口函数
SELECT 
    u.username AS admin_name,
    COUNT(r.reservation_id) AS total_reviews,
    ROUND(AVG(TIMESTAMPDIFF(MINUTE, r.created_at, r.review_time)) / 60.0, 2) AS avg_review_hours,
    SUM(CASE WHEN r.status = 'approved' THEN 1 ELSE 0 END) AS approved_count,
    ROUND(SUM(CASE WHEN r.status = 'approved' THEN 1 ELSE 0 END) * 100.0 / COUNT(r.reservation_id), 2) AS approval_rate,
    DENSE_RANK() OVER (ORDER BY COUNT(r.reservation_id) DESC) AS workload_rank,
    DENSE_RANK() OVER (ORDER BY AVG(TIMESTAMPDIFF(MINUTE, r.created_at, r.review_time))) AS efficiency_rank
FROM Users u
JOIN Reservations r ON u.user_id = r.reviewer_id
WHERE u.role IN ('staff', 'admin')
  AND r.review_time IS NOT NULL
GROUP BY u.user_id, u.username
ORDER BY total_reviews DESC;


-- =========================================================
-- 第五部分：时间序列分析
-- =========================================================

-- 查询11：生成过去30天每天的访客统计（包含无预约的日期）
-- 展示：日期序列生成，LEFT JOIN
WITH RECURSIVE date_series AS (
    SELECT CURDATE() - INTERVAL 29 DAY AS date
    UNION ALL
    SELECT date + INTERVAL 1 DAY
    FROM date_series
    WHERE date < CURDATE()
)
SELECT 
    ds.date,
    DAYNAME(ds.date) AS day_of_week,
    COALESCE(COUNT(r.reservation_id), 0) AS total_reservations,
    COALESCE(SUM(CASE WHEN r.status = 'approved' THEN 1 ELSE 0 END), 0) AS approved,
    COALESCE(SUM(CASE WHEN r.status = 'completed' THEN 1 ELSE 0 END), 0) AS completed,
    COALESCE(COUNT(DISTINCT r.visitor_id), 0) AS unique_visitors
FROM date_series ds
LEFT JOIN Reservations r ON ds.date = r.visit_date
GROUP BY ds.date
ORDER BY ds.date;


-- 查询12：识别访客流量的异常日期（统计离群值）
-- 展示：子查询，标准差计算
WITH daily_stats AS (
    SELECT 
        visit_date,
        COUNT(*) AS daily_count
    FROM Reservations
    WHERE visit_date >= CURDATE() - INTERVAL 90 DAY
    GROUP BY visit_date
),
statistics AS (
    SELECT 
        AVG(daily_count) AS avg_count,
        STDDEV(daily_count) AS stddev_count
    FROM daily_stats
)
SELECT 
    ds.visit_date,
    ds.daily_count,
    s.avg_count,
    s.stddev_count,
    ROUND((ds.daily_count - s.avg_count) / NULLIF(s.stddev_count, 0), 2) AS z_score,
    CASE 
        WHEN ABS((ds.daily_count - s.avg_count) / NULLIF(s.stddev_count, 0)) > 2 THEN '异常高/低'
        WHEN ABS((ds.daily_count - s.avg_count) / NULLIF(s.stddev_count, 0)) > 1 THEN '偏高/偏低'
        ELSE '正常'
    END AS anomaly_flag
FROM daily_stats ds
CROSS JOIN statistics s
ORDER BY ABS((ds.daily_count - s.avg_count) / NULLIF(s.stddev_count, 0)) DESC;


-- =========================================================
-- 第六部分：复杂业务逻辑查询
-- =========================================================

-- 查询13：检测预约时间冲突（同一地点同一时段）
-- 展示：自连接，时间重叠检测
SELECT 
    r1.reservation_id AS reservation1_id,
    r2.reservation_id AS reservation2_id,
    l.location_name,
    r1.visit_date,
    CONCAT(r1.visit_time_start, ' - ', r1.visit_time_end) AS time1,
    CONCAT(r2.visit_time_start, ' - ', r2.visit_time_end) AS time2,
    u1.username AS visitor1,
    u2.username AS visitor2,
    r1.status AS status1,
    r2.status AS status2
FROM Reservations r1
JOIN Reservations r2 ON r1.location_id = r2.location_id 
                     AND r1.visit_date = r2.visit_date
                     AND r1.reservation_id < r2.reservation_id
JOIN Locations l ON r1.location_id = l.location_id
JOIN Users u1 ON r1.visitor_id = u1.user_id
JOIN Users u2 ON r2.visitor_id = u2.user_id
WHERE r1.status IN ('pending', 'approved')
  AND r2.status IN ('pending', 'approved')
  AND (r1.visit_time_start < r2.visit_time_end AND r1.visit_time_end > r2.visit_time_start)
ORDER BY r1.visit_date, r1.visit_time_start;


-- 查询14：识别"问题访客"（高取消率，多次未到场）
-- 展示：复杂的CASE表达式，多条件筛选
SELECT 
    u.user_id,
    u.username,
    u.email,
    u.phone,
    COUNT(r.reservation_id) AS total_reservations,
    SUM(CASE WHEN r.status = 'cancelled' THEN 1 ELSE 0 END) AS cancelled_count,
    SUM(CASE 
        WHEN r.status = 'approved' 
        AND r.visit_date < CURDATE() 
        AND (SELECT status FROM CheckIns WHERE reservation_id = r.reservation_id) = 'not_arrived'
        THEN 1 ELSE 0 
    END) AS no_show_count,
    ROUND(SUM(CASE WHEN r.status = 'cancelled' THEN 1 ELSE 0 END) * 100.0 / COUNT(r.reservation_id), 2) AS cancellation_rate,
    CASE 
        WHEN SUM(CASE WHEN r.status = 'cancelled' THEN 1 ELSE 0 END) >= 3 THEN '高取消率'
        WHEN SUM(CASE 
            WHEN r.status = 'approved' AND r.visit_date < CURDATE() 
            AND (SELECT status FROM CheckIns WHERE reservation_id = r.reservation_id) = 'not_arrived'
            THEN 1 ELSE 0 END) >= 3 THEN '多次未到'
        ELSE '正常'
    END AS risk_level,
    IF(EXISTS(SELECT 1 FROM Blacklist WHERE user_id = u.user_id AND is_active = TRUE), 'Yes', 'No') AS is_blacklisted
FROM Users u
JOIN Reservations r ON u.user_id = r.visitor_id
WHERE u.role = 'visitor'
GROUP BY u.user_id, u.username, u.email, u.phone
HAVING no_show_count >= 2 OR cancellation_rate >= 30
ORDER BY no_show_count DESC, cancellation_rate DESC;


-- 查询15：预测未来一周最繁忙的时段
-- 展示：UNION ALL, 聚合分析
SELECT 
    visit_date AS future_date,
    DAYNAME(visit_date) AS day_name,
    CASE 
        WHEN HOUR(visit_time_start) BETWEEN 8 AND 12 THEN '上午'
        WHEN HOUR(visit_time_start) BETWEEN 12 AND 14 THEN '中午'
        ELSE '下午'
    END AS time_period,
    COUNT(*) AS booking_count,
    GROUP_CONCAT(DISTINCT l.location_name ORDER BY l.location_name SEPARATOR ', ') AS booked_locations,
    CASE 
        WHEN COUNT(*) >= 10 THEN '🔴 很忙'
        WHEN COUNT(*) >= 5 THEN '🟡 较忙'
        ELSE '🟢 空闲'
    END AS busy_level
FROM Reservations r
JOIN Locations l ON r.location_id = l.location_id
WHERE visit_date BETWEEN CURDATE() AND CURDATE() + INTERVAL 7 DAY
  AND status IN ('pending', 'approved')
GROUP BY visit_date, day_name, time_period
ORDER BY visit_date, time_period;


-- =========================================================
-- 第七部分：性能测试查询
-- =========================================================

-- 查询16：使用EXPLAIN分析查询性能
EXPLAIN ANALYZE
SELECT 
    r.reservation_id,
    u.username,
    l.location_name,
    r.visit_date,
    r.status
FROM Reservations r
JOIN Users u ON r.visitor_id = u.user_id
JOIN Locations l ON r.location_id = l.location_id
WHERE r.visit_date BETWEEN CURDATE() AND CURDATE() + INTERVAL 30 DAY
  AND r.status = 'approved'
ORDER BY r.visit_date;


-- 查询17：全文搜索示例（搜索预约目的）
SELECT 
    r.reservation_id,
    u.username,
    l.location_name,
    r.visit_date,
    r.purpose,
    MATCH(r.purpose) AGAINST('参观 OR 会议' IN BOOLEAN MODE) AS relevance_score
FROM Reservations r
JOIN Users u ON r.visitor_id = u.user_id
JOIN Locations l ON r.location_id = l.location_id
WHERE MATCH(r.purpose) AGAINST('参观 OR 会议' IN BOOLEAN MODE)
ORDER BY relevance_score DESC;


-- =========================================================
-- 数据质量检查查询
-- =========================================================

-- 查询18：数据完整性检查
SELECT 
    '孤立的签到记录（无对应预约）' AS check_name,
    COUNT(*) AS issue_count
FROM CheckIns c
LEFT JOIN Reservations r ON c.reservation_id = r.reservation_id
WHERE r.reservation_id IS NULL

UNION ALL

SELECT 
    '已批准但无签到记录的预约',
    COUNT(*)
FROM Reservations r
LEFT JOIN CheckIns c ON r.reservation_id = c.reservation_id
WHERE r.status = 'approved'
  AND c.checkin_id IS NULL

UNION ALL

SELECT 
    '逾期未审批的预约',
    COUNT(*)
FROM Reservations
WHERE status = 'pending'
  AND visit_date < CURDATE();


SELECT '✅ 复杂查询脚本完成！' AS Status;
SELECT '🔍 共18个高级查询示例，展示SQL核心能力' AS Info;

-- =========================================================
-- 查询说明总结：
--
-- 本文件包含18个复杂查询，涵盖：
-- ✅ 多表连接（INNER JOIN, LEFT JOIN, CROSS JOIN）
-- ✅ 子查询（标量子查询，相关子查询，EXISTS）
-- ✅ 聚合函数（COUNT, SUM, AVG, ROLLUP）
-- ✅ 窗口函数（RANK, ROW_NUMBER, LAG, SUM OVER）
-- ✅ 时间序列分析（递归CTE，日期生成）
-- ✅ 复杂业务逻辑（冲突检测，异常识别）
-- ✅ 全文搜索（MATCH AGAINST）
-- ✅ 性能分析（EXPLAIN ANALYZE）
--
-- 这些查询可以用于：
-- - 项目演示
-- - 报告展示
-- - 性能测试
-- - 数据分析
-- =========================================================

