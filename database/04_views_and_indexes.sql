-- =========================================================
-- CUHK(SZ) Visitor Management System - Views and Indexes
-- Version: 1.0
-- Date: 2025-10-30
-- Purpose: Create views to simplify queries and optimize indexes to improve performance
-- =========================================================

USE visitor_management;

-- =========================================================
-- Part 1: Views
-- =========================================================

-- Drop existing views
DROP VIEW IF EXISTS v_pending_reservations;
DROP VIEW IF EXISTS v_today_visitors;
DROP VIEW IF EXISTS v_visitor_dashboard;
DROP VIEW IF EXISTS v_location_usage;
DROP VIEW IF EXISTS v_user_reservation_summary;
DROP VIEW IF EXISTS v_approval_workload;
DROP VIEW IF EXISTS v_monthly_statistics;
DROP VIEW IF EXISTS v_overdue_reservations;


-- =========================================================
-- View 1: Pending Reservations View
-- Purpose: Facilitate admins viewing all pending reservations with detailed information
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
    
    -- Urgency indicator
    CASE 
        WHEN DATEDIFF(r.visit_date, CURDATE()) = 0 THEN 'Today'
        WHEN DATEDIFF(r.visit_date, CURDATE()) = 1 THEN 'Tomorrow'
        WHEN DATEDIFF(r.visit_date, CURDATE()) <= 3 THEN 'This Week'
        ELSE 'Normal'
    END AS urgency_label,
    
    -- Priority score (closer date = higher score)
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
-- View 2: Today's Visitors View
-- Purpose: Display all expected visitors for today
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
    
    -- Status description
    CASE 
        WHEN c.status = 'checked_out' THEN '✅ Checked Out'
        WHEN c.status = 'checked_in' THEN '🟢 Checked In'
        WHEN r.status = 'approved' AND c.status = 'not_arrived' THEN '⏰ Awaiting Arrival'
        WHEN r.status = 'pending' THEN '⏳ Pending Approval'
        ELSE '❌ Cancelled'
    END AS status_label
    
FROM Reservations r
JOIN Users u ON r.visitor_id = u.user_id
JOIN Locations l ON r.location_id = l.location_id
LEFT JOIN CheckIns c ON r.reservation_id = c.reservation_id
WHERE r.visit_date = CURDATE()
  AND r.status IN ('pending', 'approved', 'completed')
ORDER BY r.visit_time_start ASC;


-- =========================================================
-- View 3: Visitor Traffic Dashboard
-- Purpose: Visitor statistics for the last 30 days (for visualization)
-- =========================================================

CREATE VIEW v_visitor_dashboard AS
SELECT 
    DATE(r.visit_date) AS date,
    COUNT(r.reservation_id) AS total_reservations,
    COUNT(DISTINCT r.visitor_id) AS unique_visitors,
    
    -- Grouped by status
    SUM(CASE WHEN r.status = 'pending' THEN 1 ELSE 0 END) AS pending_count,
    SUM(CASE WHEN r.status = 'approved' THEN 1 ELSE 0 END) AS approved_count,
    SUM(CASE WHEN r.status = 'denied' THEN 1 ELSE 0 END) AS denied_count,
    SUM(CASE WHEN r.status = 'completed' THEN 1 ELSE 0 END) AS completed_count,
    SUM(CASE WHEN r.status = 'cancelled' THEN 1 ELSE 0 END) AS cancelled_count,
    
    -- Percentages
    ROUND(SUM(CASE WHEN r.status = 'approved' THEN 1 ELSE 0 END) * 100.0 / COUNT(r.reservation_id), 2) AS approval_rate,
    ROUND(SUM(CASE WHEN r.status = 'completed' THEN 1 ELSE 0 END) * 100.0 / COUNT(r.reservation_id), 2) AS completion_rate,
    
    -- Day of week
    DAYNAME(r.visit_date) AS day_of_week
    
FROM Reservations r
WHERE r.visit_date >= DATE_SUB(CURDATE(), INTERVAL 30 DAY)
GROUP BY DATE(r.visit_date)
ORDER BY date DESC;


-- =========================================================
-- View 4: Location Usage View
-- Purpose: Real-time display of location usage status and statistics
-- =========================================================

CREATE VIEW v_location_usage AS
SELECT 
    l.location_id,
    l.location_name,
    l.building,
    l.floor,
    l.capacity,
    l.is_available,
    
    -- Total reservations
    COUNT(r.reservation_id) AS total_reservations,
    
    -- Reservations in last 30 days
    SUM(CASE WHEN r.visit_date >= DATE_SUB(CURDATE(), INTERVAL 30 DAY) THEN 1 ELSE 0 END) AS recent_30days_count,
    
    -- Completed visits
    SUM(CASE WHEN r.status = 'completed' THEN 1 ELSE 0 END) AS completed_visits,
    
    -- Utilization rate
    ROUND(
        SUM(CASE WHEN r.status = 'completed' THEN 1 ELSE 0 END) * 100.0 / 
        NULLIF(COUNT(r.reservation_id), 0), 
        2
    ) AS utilization_rate,
    
    -- Today's bookings
    SUM(CASE WHEN r.visit_date = CURDATE() AND r.status IN ('approved', 'completed') THEN 1 ELSE 0 END) AS today_bookings,
    
    -- Average daily bookings (last 30 days)
    ROUND(
        SUM(CASE WHEN r.visit_date >= DATE_SUB(CURDATE(), INTERVAL 30 DAY) THEN 1 ELSE 0 END) / 30.0,
        2
    ) AS avg_daily_bookings,
    
    -- Last booking time
    MAX(r.created_at) AS last_booking_time
    
FROM Locations l
LEFT JOIN Reservations r ON l.location_id = r.location_id
GROUP BY l.location_id, l.location_name, l.building, l.floor, l.capacity, l.is_available
ORDER BY recent_30days_count DESC;


-- =========================================================
-- View 5: User Reservation Summary
-- Purpose: Reservation statistics for each user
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
    
    -- Reservation statistics
    COUNT(r.reservation_id) AS total_reservations,
    SUM(CASE WHEN r.status = 'pending' THEN 1 ELSE 0 END) AS pending_count,
    SUM(CASE WHEN r.status = 'approved' THEN 1 ELSE 0 END) AS approved_count,
    SUM(CASE WHEN r.status = 'completed' THEN 1 ELSE 0 END) AS completed_count,
    SUM(CASE WHEN r.status = 'denied' THEN 1 ELSE 0 END) AS denied_count,
    SUM(CASE WHEN r.status = 'cancelled' THEN 1 ELSE 0 END) AS cancelled_count,
    
    -- Recent reservation time
    MAX(r.created_at) AS last_reservation_time,
    MAX(r.visit_date) AS last_visit_date,
    
    -- No-show count
    SUM(CASE 
        WHEN r.status = 'approved' 
        AND r.visit_date < CURDATE() 
        AND (SELECT status FROM CheckIns WHERE reservation_id = r.reservation_id) = 'not_arrived'
        THEN 1 ELSE 0 
    END) AS no_show_count,
    
    -- Credit score (simple calculation)
    GREATEST(0, 100 - 
        SUM(CASE WHEN r.status = 'denied' THEN 10 ELSE 0 END) - 
        SUM(CASE WHEN r.status = 'cancelled' THEN 5 ELSE 0 END)
    ) AS credit_score,
    
    -- Is blacklisted
    IF(EXISTS(SELECT 1 FROM Blacklist WHERE user_id = u.user_id AND is_active = TRUE), 'Yes', 'No') AS is_blacklisted
    
FROM Users u
LEFT JOIN Reservations r ON u.user_id = r.visitor_id
WHERE u.role = 'visitor'
GROUP BY u.user_id, u.username, u.email, u.phone, u.affiliation, u.role, u.status
ORDER BY total_reservations DESC;


-- =========================================================
-- View 6: Admin Approval Workload View
-- Purpose: Statistics on each admin's approval activities
-- =========================================================

CREATE VIEW v_approval_workload AS
SELECT 
    u.user_id,
    u.username AS admin_name,
    u.email,
    u.role,
    
    -- Approval statistics
    COUNT(r.reservation_id) AS total_reviews,
    SUM(CASE WHEN r.status = 'approved' THEN 1 ELSE 0 END) AS approved_count,
    SUM(CASE WHEN r.status = 'denied' THEN 1 ELSE 0 END) AS denied_count,
    
    -- Approval rate
    ROUND(
        SUM(CASE WHEN r.status = 'approved' THEN 1 ELSE 0 END) * 100.0 / 
        NULLIF(COUNT(r.reservation_id), 0), 
        2
    ) AS approval_rate,
    
    -- Average review time (hours)
    ROUND(
        AVG(TIMESTAMPDIFF(MINUTE, r.created_at, r.review_time)) / 60.0, 
        2
    ) AS avg_review_hours,
    
    -- This month's reviews
    SUM(CASE 
        WHEN YEAR(r.review_time) = YEAR(CURDATE()) 
        AND MONTH(r.review_time) = MONTH(CURDATE()) 
        THEN 1 ELSE 0 
    END) AS this_month_reviews,
    
    -- Last review time
    MAX(r.review_time) AS last_review_time
    
FROM Users u
LEFT JOIN Reservations r ON u.user_id = r.reviewer_id
WHERE u.role IN ('staff', 'admin')
GROUP BY u.user_id, u.username, u.email, u.role
ORDER BY total_reviews DESC;


-- =========================================================
-- View 7: Monthly Statistics View
-- Purpose: Monthly visitor data statistics
-- =========================================================

CREATE VIEW v_monthly_statistics AS
SELECT 
    YEAR(r.visit_date) AS year,
    MONTH(r.visit_date) AS month,
    DATE_FORMAT(r.visit_date, '%Y-%m') AS year_month,
    
    -- Basic statistics
    COUNT(r.reservation_id) AS total_reservations,
    COUNT(DISTINCT r.visitor_id) AS unique_visitors,
    
    -- Statistics by status
    SUM(CASE WHEN r.status = 'approved' THEN 1 ELSE 0 END) AS approved_count,
    SUM(CASE WHEN r.status = 'completed' THEN 1 ELSE 0 END) AS completed_count,
    SUM(CASE WHEN r.status = 'denied' THEN 1 ELSE 0 END) AS denied_count,
    
    -- Average daily visitors
    ROUND(COUNT(r.reservation_id) / DAY(LAST_DAY(r.visit_date)), 2) AS avg_daily_visitors,
    
    -- Top location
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
-- View 8: Overdue Reservations View
-- Purpose: Display all overdue unprocessed reservations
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
    
    -- Issue type
    CASE 
        WHEN r.status = 'pending' AND r.visit_date < CURDATE() 
            THEN 'Overdue Unapproved'
        WHEN r.status = 'approved' AND r.visit_date < CURDATE() AND c.status = 'not_arrived' 
            THEN 'Overdue No Check-in'
        ELSE 'Other'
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
-- Part 2: Additional Index Optimization
-- =========================================================

-- Note: Primary indexes were created during table creation, here we add some additional optimization indexes

-- Index for common time range queries
CREATE INDEX idx_reservations_date_status ON Reservations(visit_date, status);

-- Composite index for approval workflow
CREATE INDEX idx_reservations_status_created ON Reservations(status, created_at);

-- Optimization for notification queries
CREATE INDEX idx_notifications_user_type_read ON Notifications(user_id, type, is_read);

-- Optimization for log queries
CREATE INDEX idx_auditlogs_timestamp_action ON AuditLogs(timestamp, action);

-- Optimization for check-in status queries
CREATE INDEX idx_checkins_status_time ON CheckIns(status, checkin_time);


-- =========================================================
-- View All Views
-- =========================================================

SHOW FULL TABLES WHERE Table_type = 'VIEW';

SELECT '✅ Views and indexes created successfully!' AS Status;
SELECT '👁️ 8 views created to simplify complex queries' AS Info;
SELECT '🚀 5 additional optimization indexes added to improve query performance' AS Info2;


-- =========================================================
-- View Usage Examples:
--
-- 1. View pending approvals:
--    SELECT * FROM v_pending_reservations;
--
-- 2. View today's visitors:
--    SELECT * FROM v_today_visitors;
--
-- 3. View visitor traffic trends:
--    SELECT * FROM v_visitor_dashboard;
--
-- 4. View location usage:
--    SELECT * FROM v_location_usage ORDER BY utilization_rate DESC;
--
-- 5. View user statistics:
--    SELECT * FROM v_user_reservation_summary WHERE credit_score < 80;
--
-- 6. View admin workload:
--    SELECT * FROM v_approval_workload;
--
-- 7. View monthly statistics:
--    SELECT * FROM v_monthly_statistics WHERE year = 2025;
--
-- 8. View overdue reservations:
--    SELECT * FROM v_overdue_reservations;
--
-- =========================================================

