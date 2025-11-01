-- =========================================================
-- CUHK(SZ) 访客管理系统 - 视图和索引脚本
-- 版本: 1.0
-- 日期: 2025-10-30
-- 用途：创建视图简化查询，优化索引提升性能
-- =========================================================

USE visitor_management;

-- =========================================================
-- 第一部分：视图（Views）
-- =========================================================

-- 删除已存在的视图
DROP VIEW IF EXISTS v_pending_reservations;
DROP VIEW IF EXISTS v_today_visitors;
DROP VIEW IF EXISTS v_visitor_dashboard;
DROP VIEW IF EXISTS v_location_usage;
DROP VIEW IF EXISTS v_user_reservation_summary;
DROP VIEW IF EXISTS v_approval_workload;
DROP VIEW IF EXISTS v_monthly_statistics;
DROP VIEW IF EXISTS v_overdue_reservations;


-- =========================================================
-- 视图1：待审批预约视图
-- 用途：方便管理员查看所有待审批预约的详细信息
-- =========================================================

CREATE VIEW v_pending_reservations AS
SELECT 
    r.reservation_id,
    r.visitor_id,
    u.username AS visitor_name,
    u.email AS visitor_email,
    u.phone AS visitor_phone,
    u.affiliation AS visitor_affiliation,
    r.visit_date,
    r.visit_time_start,
    r.visit_time_end,
    CONCAT(r.visit_time_start, ' - ', r.visit_time_end) AS time_range,
    r.location_id,
    l.location_name,
    l.building,
    r.purpose,
    r.created_at AS submitted_at,
    DATEDIFF(r.visit_date, CURDATE()) AS days_until_visit,
    TIMESTAMPDIFF(HOUR, r.created_at, NOW()) AS hours_waiting,
    
    -- 紧急程度标识
    CASE 
        WHEN DATEDIFF(r.visit_date, CURDATE()) = 0 THEN '今天'
        WHEN DATEDIFF(r.visit_date, CURDATE()) = 1 THEN '明天'
        WHEN DATEDIFF(r.visit_date, CURDATE()) <= 3 THEN '本周'
        ELSE '正常'
    END AS urgency_label,
    
    -- 优先级评分（日期越近分数越高）
    CASE 
        WHEN DATEDIFF(r.visit_date, CURDATE()) = 0 THEN 100
        WHEN DATEDIFF(r.visit_date, CURDATE()) = 1 THEN 90
        WHEN DATEDIFF(r.visit_date, CURDATE()) <= 3 THEN 70
        ELSE 50
    END AS priority_score
    
FROM Reservations r
JOIN Users u ON r.visitor_id = u.user_id
JOIN Locations l ON r.location_id = l.location_id
WHERE r.status = 'pending'
ORDER BY priority_score DESC, r.created_at ASC;


-- =========================================================
-- 视图2：今日访客视图
-- 用途：显示今天所有预期到访的访客信息
-- =========================================================

CREATE VIEW v_today_visitors AS
SELECT 
    r.reservation_id,
    u.username AS visitor_name,
    u.phone AS visitor_phone,
    u.affiliation,
    l.location_name,
    l.building,
    r.visit_time_start,
    r.visit_time_end,
    r.purpose,
    r.status AS reservation_status,
    c.status AS checkin_status,
    c.checkin_time,
    c.checkout_time,
    c.qr_code,
    
    -- 状态描述
    CASE 
        WHEN c.status = 'checked_out' THEN '✅ 已签出'
        WHEN c.status = 'checked_in' THEN '🟢 已签到'
        WHEN r.status = 'approved' AND c.status = 'not_arrived' THEN '⏰ 待到访'
        WHEN r.status = 'pending' THEN '⏳ 待审批'
        ELSE '❌ 已取消'
    END AS status_label
    
FROM Reservations r
JOIN Users u ON r.visitor_id = u.user_id
JOIN Locations l ON r.location_id = l.location_id
LEFT JOIN CheckIns c ON r.reservation_id = c.reservation_id
WHERE r.visit_date = CURDATE()
  AND r.status IN ('pending', 'approved', 'completed')
ORDER BY r.visit_time_start ASC;


-- =========================================================
-- 视图3：访客流量仪表板
-- 用途：最近30天的访客统计数据（用于可视化）
-- =========================================================

CREATE VIEW v_visitor_dashboard AS
SELECT 
    DATE(r.visit_date) AS date,
    COUNT(r.reservation_id) AS total_reservations,
    COUNT(DISTINCT r.visitor_id) AS unique_visitors,
    
    -- 按状态分类
    SUM(CASE WHEN r.status = 'pending' THEN 1 ELSE 0 END) AS pending_count,
    SUM(CASE WHEN r.status = 'approved' THEN 1 ELSE 0 END) AS approved_count,
    SUM(CASE WHEN r.status = 'denied' THEN 1 ELSE 0 END) AS denied_count,
    SUM(CASE WHEN r.status = 'completed' THEN 1 ELSE 0 END) AS completed_count,
    SUM(CASE WHEN r.status = 'cancelled' THEN 1 ELSE 0 END) AS cancelled_count,
    
    -- 百分比
    ROUND(SUM(CASE WHEN r.status = 'approved' THEN 1 ELSE 0 END) * 100.0 / COUNT(r.reservation_id), 2) AS approval_rate,
    ROUND(SUM(CASE WHEN r.status = 'completed' THEN 1 ELSE 0 END) * 100.0 / COUNT(r.reservation_id), 2) AS completion_rate,
    
    -- 星期几
    DAYNAME(r.visit_date) AS day_of_week
    
FROM Reservations r
WHERE r.visit_date >= DATE_SUB(CURDATE(), INTERVAL 30 DAY)
GROUP BY DATE(r.visit_date)
ORDER BY date DESC;


-- =========================================================
-- 视图4：地点使用情况视图
-- 用途：实时显示各地点的使用状态和统计
-- =========================================================

CREATE VIEW v_location_usage AS
SELECT 
    l.location_id,
    l.location_name,
    l.building,
    l.floor,
    l.capacity,
    l.is_available,
    
    -- 总预约数
    COUNT(r.reservation_id) AS total_reservations,
    
    -- 最近30天的预约数
    SUM(CASE WHEN r.visit_date >= DATE_SUB(CURDATE(), INTERVAL 30 DAY) THEN 1 ELSE 0 END) AS recent_30days_count,
    
    -- 已完成的访问数
    SUM(CASE WHEN r.status = 'completed' THEN 1 ELSE 0 END) AS completed_visits,
    
    -- 使用率
    ROUND(
        SUM(CASE WHEN r.status = 'completed' THEN 1 ELSE 0 END) * 100.0 / 
        NULLIF(COUNT(r.reservation_id), 0), 
        2
    ) AS utilization_rate,
    
    -- 今天的预约数
    SUM(CASE WHEN r.visit_date = CURDATE() AND r.status IN ('approved', 'completed') THEN 1 ELSE 0 END) AS today_bookings,
    
    -- 平均每天预约数（最近30天）
    ROUND(
        SUM(CASE WHEN r.visit_date >= DATE_SUB(CURDATE(), INTERVAL 30 DAY) THEN 1 ELSE 0 END) / 30.0,
        2
    ) AS avg_daily_bookings,
    
    -- 最后一次预约时间
    MAX(r.created_at) AS last_booking_time
    
FROM Locations l
LEFT JOIN Reservations r ON l.location_id = r.location_id
GROUP BY l.location_id, l.location_name, l.building, l.floor, l.capacity, l.is_available
ORDER BY recent_30days_count DESC;


-- =========================================================
-- 视图5：用户预约摘要
-- 用途：每个用户的预约统计信息
-- =========================================================

CREATE VIEW v_user_reservation_summary AS
SELECT 
    u.user_id,
    u.username,
    u.email,
    u.phone,
    u.affiliation,
    u.role,
    u.status AS account_status,
    
    -- 预约统计
    COUNT(r.reservation_id) AS total_reservations,
    SUM(CASE WHEN r.status = 'pending' THEN 1 ELSE 0 END) AS pending_count,
    SUM(CASE WHEN r.status = 'approved' THEN 1 ELSE 0 END) AS approved_count,
    SUM(CASE WHEN r.status = 'completed' THEN 1 ELSE 0 END) AS completed_count,
    SUM(CASE WHEN r.status = 'denied' THEN 1 ELSE 0 END) AS denied_count,
    SUM(CASE WHEN r.status = 'cancelled' THEN 1 ELSE 0 END) AS cancelled_count,
    
    -- 最近预约时间
    MAX(r.created_at) AS last_reservation_time,
    MAX(r.visit_date) AS last_visit_date,
    
    -- 未签到次数（no-show）
    SUM(CASE 
        WHEN r.status = 'approved' 
        AND r.visit_date < CURDATE() 
        AND (SELECT status FROM CheckIns WHERE reservation_id = r.reservation_id) = 'not_arrived'
        THEN 1 ELSE 0 
    END) AS no_show_count,
    
    -- 信用评分（简单计算）
    GREATEST(0, 100 - 
        SUM(CASE WHEN r.status = 'denied' THEN 10 ELSE 0 END) - 
        SUM(CASE WHEN r.status = 'cancelled' THEN 5 ELSE 0 END)
    ) AS credit_score,
    
    -- 是否在黑名单
    IF(EXISTS(SELECT 1 FROM Blacklist WHERE user_id = u.user_id AND is_active = TRUE), 'Yes', 'No') AS is_blacklisted
    
FROM Users u
LEFT JOIN Reservations r ON u.user_id = r.visitor_id
WHERE u.role = 'visitor'
GROUP BY u.user_id, u.username, u.email, u.phone, u.affiliation, u.role, u.status
ORDER BY total_reservations DESC;


-- =========================================================
-- 视图6：管理员审批工作量视图
-- 用途：统计每个管理员的审批情况
-- =========================================================

CREATE VIEW v_approval_workload AS
SELECT 
    u.user_id,
    u.username AS admin_name,
    u.email,
    u.role,
    
    -- 审批统计
    COUNT(r.reservation_id) AS total_reviews,
    SUM(CASE WHEN r.status = 'approved' THEN 1 ELSE 0 END) AS approved_count,
    SUM(CASE WHEN r.status = 'denied' THEN 1 ELSE 0 END) AS denied_count,
    
    -- 审批率
    ROUND(
        SUM(CASE WHEN r.status = 'approved' THEN 1 ELSE 0 END) * 100.0 / 
        NULLIF(COUNT(r.reservation_id), 0), 
        2
    ) AS approval_rate,
    
    -- 平均审批时间（小时）
    ROUND(
        AVG(TIMESTAMPDIFF(MINUTE, r.created_at, r.review_time)) / 60.0, 
        2
    ) AS avg_review_hours,
    
    -- 本月审批数
    SUM(CASE 
        WHEN YEAR(r.review_time) = YEAR(CURDATE()) 
        AND MONTH(r.review_time) = MONTH(CURDATE()) 
        THEN 1 ELSE 0 
    END) AS this_month_reviews,
    
    -- 最后审批时间
    MAX(r.review_time) AS last_review_time
    
FROM Users u
LEFT JOIN Reservations r ON u.user_id = r.reviewer_id
WHERE u.role IN ('staff', 'admin')
GROUP BY u.user_id, u.username, u.email, u.role
ORDER BY total_reviews DESC;


-- =========================================================
-- 视图7：月度统计视图
-- 用途：按月统计访客数据
-- =========================================================

CREATE VIEW v_monthly_statistics AS
SELECT 
    YEAR(r.visit_date) AS year,
    MONTH(r.visit_date) AS month,
    DATE_FORMAT(r.visit_date, '%Y-%m') AS year_month,
    
    -- 基本统计
    COUNT(r.reservation_id) AS total_reservations,
    COUNT(DISTINCT r.visitor_id) AS unique_visitors,
    
    -- 按状态统计
    SUM(CASE WHEN r.status = 'approved' THEN 1 ELSE 0 END) AS approved_count,
    SUM(CASE WHEN r.status = 'completed' THEN 1 ELSE 0 END) AS completed_count,
    SUM(CASE WHEN r.status = 'denied' THEN 1 ELSE 0 END) AS denied_count,
    
    -- 平均每天访客数
    ROUND(COUNT(r.reservation_id) / DAY(LAST_DAY(r.visit_date)), 2) AS avg_daily_visitors,
    
    -- 最热门地点
    (SELECT l.location_name 
     FROM Reservations r2 
     JOIN Locations l ON r2.location_id = l.location_id
     WHERE YEAR(r2.visit_date) = YEAR(r.visit_date) 
       AND MONTH(r2.visit_date) = MONTH(r.visit_date)
     GROUP BY l.location_id
     ORDER BY COUNT(*) DESC
     LIMIT 1
    ) AS top_location
    
FROM Reservations r
GROUP BY YEAR(r.visit_date), MONTH(r.visit_date)
ORDER BY year DESC, month DESC;


-- =========================================================
-- 视图8：逾期预约视图
-- 用途：显示所有逾期未处理的预约
-- =========================================================

CREATE VIEW v_overdue_reservations AS
SELECT 
    r.reservation_id,
    u.username AS visitor_name,
    u.email,
    u.phone,
    r.visit_date,
    r.visit_time_start,
    l.location_name,
    r.status,
    c.status AS checkin_status,
    DATEDIFF(CURDATE(), r.visit_date) AS days_overdue,
    
    -- 问题类型
    CASE 
        WHEN r.status = 'pending' AND r.visit_date < CURDATE() 
            THEN '逾期未审批'
        WHEN r.status = 'approved' AND r.visit_date < CURDATE() AND c.status = 'not_arrived' 
            THEN '逾期未签到'
        ELSE '其他'
    END AS issue_type
    
FROM Reservations r
JOIN Users u ON r.visitor_id = u.user_id
JOIN Locations l ON r.location_id = l.location_id
LEFT JOIN CheckIns c ON r.reservation_id = c.reservation_id
WHERE (
    (r.status = 'pending' AND r.visit_date < CURDATE()) OR
    (r.status = 'approved' AND r.visit_date < CURDATE() AND c.status = 'not_arrived')
)
ORDER BY days_overdue DESC;


-- =========================================================
-- 第二部分：额外索引优化
-- =========================================================

-- 注意：主要索引已在建表时创建，这里添加一些额外的优化索引

-- 为常用的时间范围查询创建索引
CREATE INDEX idx_reservations_date_status ON Reservations(visit_date, status);

-- 为审批工作流创建复合索引
CREATE INDEX idx_reservations_status_created ON Reservations(status, created_at);

-- 为通知查询优化
CREATE INDEX idx_notifications_user_type_read ON Notifications(user_id, type, is_read);

-- 为日志查询优化
CREATE INDEX idx_auditlogs_timestamp_action ON AuditLogs(timestamp, action);

-- 为签到状态查询优化
CREATE INDEX idx_checkins_status_time ON CheckIns(status, checkin_time);


-- =========================================================
-- 查看所有视图
-- =========================================================

SHOW FULL TABLES WHERE Table_type = 'VIEW';

SELECT '✅ 视图和索引创建成功！' AS Status;
SELECT '👁️ 共创建8个视图，简化复杂查询' AS Info;
SELECT '🚀 添加5个额外优化索引，提升查询性能' AS Info2;


-- =========================================================
-- 视图使用示例：
--
-- 1. 查看待审批列表：
--    SELECT * FROM v_pending_reservations;
--
-- 2. 查看今日访客：
--    SELECT * FROM v_today_visitors;
--
-- 3. 查看访客流量趋势：
--    SELECT * FROM v_visitor_dashboard;
--
-- 4. 查看地点使用情况：
--    SELECT * FROM v_location_usage ORDER BY utilization_rate DESC;
--
-- 5. 查看用户统计：
--    SELECT * FROM v_user_reservation_summary WHERE credit_score < 80;
--
-- 6. 查看管理员工作量：
--    SELECT * FROM v_approval_workload;
--
-- 7. 查看月度统计：
--    SELECT * FROM v_monthly_statistics WHERE year = 2025;
--
-- 8. 查看逾期预约：
--    SELECT * FROM v_overdue_reservations;
--
-- =========================================================

