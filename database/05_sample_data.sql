-- =========================================================
-- CUHK(SZ) Visitor Management System - Test Data Script
-- Version: 1.0
-- Date: 2025-10-30
-- Purpose: Insert test data for development and demonstration
-- =========================================================

USE visitor_management;

-- Clear all table data (use with caution!)
SET FOREIGN_KEY_CHECKS = 0;
TRUNCATE TABLE CheckIns;
TRUNCATE TABLE Notifications;
TRUNCATE TABLE AuditLogs;
TRUNCATE TABLE Blacklist;
TRUNCATE TABLE Reservations;
TRUNCATE TABLE Locations;
TRUNCATE TABLE Users;
TRUNCATE TABLE SystemConfig;
SET FOREIGN_KEY_CHECKS = 1;

-- =========================================================
-- 1. Insert User Data
-- =========================================================

-- Admin accounts (password: admin123 / staff123, using bcrypt hash)
INSERT INTO Users (username, password_hash, email, phone, role, affiliation, status) VALUES
('admin', '$2b$12$nJOx9T92MEAh5Dzy49RBTOHnuaEguCBKFZmASSr40/Pgy757PzuwW', 'admin@cuhk.edu.cn', '13800138000', 'admin', 'CUHK(SZ)', 'active'),
('staff_wang', '$2b$12$pN.yg7p.0qUIrYvO0XHxmOneSRv3/7vHG46c2JM4irfRSDjqFiKZe', 'wang.staff@cuhk.edu.cn', '13800138001', 'staff', 'CUHK(SZ)', 'active'),
('staff_li', '$2b$12$pN.yg7p.0qUIrYvO0XHxmOneSRv3/7vHG46c2JM4irfRSDjqFiKZe', 'li.staff@cuhk.edu.cn', '13800138002', 'staff', 'CUHK(SZ)', 'active');

-- Visitor accounts (different types) (password: visitor123, using bcrypt hash)
INSERT INTO Users (username, password_hash, email, phone, role, affiliation, status) VALUES
-- Parents
('zhang_parent', '$2b$12$SHJuTV0mZvWi3W/O/e6Q7.4j0eR2JVP4GnC2JrHMpPxHwhRM9hK1y', 'zhang.parent@gmail.com', '13900139001', 'visitor', 'Parent', 'active'),
('liu_parent', '$2b$12$SHJuTV0mZvWi3W/O/e6Q7.4j0eR2JVP4GnC2JrHMpPxHwhRM9hK1y', 'liu.parent@gmail.com', '13900139002', 'visitor', 'Parent', 'active'),
('wang_parent', '$2b$12$SHJuTV0mZvWi3W/O/e6Q7.4j0eR2JVP4GnC2JrHMpPxHwhRM9hK1y', 'wang.parent@163.com', '13900139003', 'visitor', 'Parent', 'active'),

-- Alumni
('chen_alumni', '$2b$12$SHJuTV0mZvWi3W/O/e6Q7.4j0eR2JVP4GnC2JrHMpPxHwhRM9hK1y', 'chen.alumni@alumni.cuhk.edu.cn', '13900139004', 'visitor', 'Alumni', 'active'),
('li_alumni', '$2b$12$SHJuTV0mZvWi3W/O/e6Q7.4j0eR2JVP4GnC2JrHMpPxHwhRM9hK1y', 'li.alumni@alumni.cuhk.edu.cn', '13900139005', 'visitor', 'Alumni', 'active'),
('zhao_alumni', '$2b$12$SHJuTV0mZvWi3W/O/e6Q7.4j0eR2JVP4GnC2JrHMpPxHwhRM9hK1y', 'zhao.alumni@gmail.com', '13900139006', 'visitor', 'Alumni', 'active'),

-- Corporate partners
('tencent_rep', '$2b$12$SHJuTV0mZvWi3W/O/e6Q7.4j0eR2JVP4GnC2JrHMpPxHwhRM9hK1y', 'partner@tencent.com', '13900139007', 'visitor', 'Tencent', 'active'),
('huawei_rep', '$2b$12$SHJuTV0mZvWi3W/O/e6Q7.4j0eR2JVP4GnC2JrHMpPxHwhRM9hK1y', 'partner@huawei.com', '13900139008', 'visitor', 'Huawei', 'active'),
('alibaba_rep', '$2b$12$SHJuTV0mZvWi3W/O/e6Q7.4j0eR2JVP4GnC2JrHMpPxHwhRM9hK1y', 'partner@alibaba.com', '13900139009', 'visitor', 'Alibaba', 'active'),

-- Temporary visitors
('temp_visitor1', '$2b$12$SHJuTV0mZvWi3W/O/e6Q7.4j0eR2JVP4GnC2JrHMpPxHwhRM9hK1y', 'visitor1@example.com', '13900139010', 'visitor', 'Other', 'active'),
('temp_visitor2', '$2b$12$SHJuTV0mZvWi3W/O/e6Q7.4j0eR2JVP4GnC2JrHMpPxHwhRM9hK1y', 'visitor2@example.com', '13900139011', 'visitor', 'Other', 'active'),
('temp_visitor3', '$2b$12$SHJuTV0mZvWi3W/O/e6Q7.4j0eR2JVP4GnC2JrHMpPxHwhRM9hK1y', 'visitor3@example.com', '13900139012', 'visitor', 'Other', 'active'),

-- Problem user (for testing blacklist)
('problem_user', '$2b$12$SHJuTV0mZvWi3W/O/e6Q7.4j0eR2JVP4GnC2JrHMpPxHwhRM9hK1y', 'problem@example.com', '13900139099', 'visitor', 'Other', 'active');


-- =========================================================
-- 2. Insert Location Data
-- =========================================================

INSERT INTO Locations (location_name, location_name_en, building, building_en, floor, capacity, description, description_en, is_available) VALUES
-- Main visiting locations (11 locations)
('道远楼', 'Daoyuan Building', '道远楼', 'Daoyuan Building', NULL, 50, '道远楼访问区域，主要用于学术活动和会议', 'Conference and meeting rooms', TRUE),
('教学楼', 'Teaching Building', '教学楼', 'Teaching Building', NULL, 100, '教学楼访问区域，可参观教室和公共区域', 'Lecture halls and classrooms', TRUE),
('会议楼', 'Conference Building', '会议楼', 'Conference Building', NULL, 80, '会议楼访问区域，主要用于商务洽谈和会议', 'Conference and meeting facilities', TRUE),
('图书馆', 'Library', '图书馆', 'Library', NULL, 150, '图书馆访问区域，开放参观和阅览', 'Study and discussion rooms', TRUE),
('体育馆', 'Gymnasium', '体育馆', 'Gymnasium', NULL, 200, '体育馆访问区域，可参观体育设施', 'Sports and fitness facilities', TRUE),
('科研楼', 'Research Building', '科研楼', 'Research Building', NULL, 30, '科研楼访问区域，需预约参观实验室和科研展示', 'Research laboratories', TRUE),
('薯塔', 'Potato Tower', '薯塔', 'Potato Tower', NULL, 100, '薯塔访问区域，学生生活和活动中心', 'Campus landmark and observation deck', TRUE),
('逸夫书院', 'Yifu College', '逸夫书院', 'Yifu College', NULL, 80, '逸夫书院访问区域，学生宿舍和活动空间', 'College activity spaces', TRUE),
('上园', 'Upper Campus', '上园', 'Upper Campus', NULL, 120, '上园区域，暂时不对外开放', 'Garden area (currently unavailable)', FALSE),
('音乐学院', 'Music Academy', '音乐学院', 'Music Academy', NULL, 60, '音乐学院访问区域，可参观音乐厅和排练室', 'Concert hall and music facilities (currently unavailable)', TRUE),
('医学院', 'Medical School', '医学院', 'Medical School', NULL, 50, '医学院访问区域，暂时不对外开放', 'Medical facilities (currently unavailable)', FALSE);


-- =========================================================
-- 3. Insert Reservation Data (Multiple Statuses)
-- =========================================================

-- 3.1 Approved reservations (today and future)
INSERT INTO Reservations (visitor_id, visit_date, visit_time_start, visit_time_end, location_id, purpose, status, reviewer_id, review_time, review_comment, created_at) VALUES
-- Today's reservations
(4, CURDATE(), '09:00:00', '11:00:00', 1, '家长参观校园', 'approved', 2, NOW() - INTERVAL 1 DAY, '欢迎访问', NOW() - INTERVAL 2 DAY),
(5, CURDATE(), '10:00:00', '12:00:00', 3, '家长了解招生信息', 'approved', 2, NOW() - INTERVAL 1 DAY, '已安排接待', NOW() - INTERVAL 2 DAY),
(7, CURDATE(), '14:00:00', '16:00:00', 7, '校友返校参观', 'approved', 3, NOW() - INTERVAL 1 DAY, '欢迎回校', NOW() - INTERVAL 2 DAY),

-- 明天的预约
(6, CURDATE() + INTERVAL 1 DAY, '09:00:00', '11:00:00', 2, '家长参观宿舍', 'approved', 2, NOW(), '已安排', NOW() - INTERVAL 1 DAY),
(8, CURDATE() + INTERVAL 1 DAY, '14:00:00', '16:00:00', 4, '校友座谈会', 'approved', 3, NOW(), '欢迎', NOW() - INTERVAL 1 DAY),
(10, CURDATE() + INTERVAL 1 DAY, '10:00:00', '12:00:00', 5, '企业合作洽谈', 'approved', 1, NOW(), '重要客户', NOW() - INTERVAL 1 DAY),

-- 未来一周的预约
(11, CURDATE() + INTERVAL 3 DAY, '09:00:00', '11:00:00', 6, '企业招聘宣讲', 'approved', 2, NOW(), '已批准', NOW() - INTERVAL 2 DAY),
(12, CURDATE() + INTERVAL 5 DAY, '14:00:00', '17:00:00', 10, '企业参观创新中心', 'approved', 1, NOW(), '重点接待', NOW() - INTERVAL 2 DAY),
(9, CURDATE() + INTERVAL 7 DAY, '10:00:00', '12:00:00', 3, '校友分享会', 'approved', 3, NOW(), '已安排场地', NOW() - INTERVAL 3 DAY);

-- 3.2 待审批的预约
INSERT INTO Reservations (visitor_id, visit_date, visit_time_start, visit_time_end, location_id, purpose, status, created_at) VALUES
(4, CURDATE() + INTERVAL 2 DAY, '09:00:00', '11:00:00', 1, '了解本科专业设置', 'pending', NOW() - INTERVAL 3 HOUR),
(13, CURDATE() + INTERVAL 2 DAY, '14:00:00', '16:00:00', 2, '参观校园环境', 'pending', NOW() - INTERVAL 5 HOUR),
(14, CURDATE() + INTERVAL 4 DAY, '10:00:00', '12:00:00', 4, '拜访老师', 'pending', NOW() - INTERVAL 1 DAY),
(15, CURDATE() + INTERVAL 6 DAY, '13:00:00', '15:00:00', 8, '使用图书馆研讨室', 'pending', NOW() - INTERVAL 2 DAY),
(10, CURDATE() + INTERVAL 8 DAY, '09:00:00', '17:00:00', 10, '企业合作项目研讨', 'pending', NOW() - INTERVAL 12 HOUR);

-- 3.3 已拒绝的预约
INSERT INTO Reservations (visitor_id, visit_date, visit_time_start, visit_time_end, location_id, purpose, status, reviewer_id, review_time, review_comment, created_at) VALUES
(13, CURDATE() + INTERVAL 1 DAY, '08:00:00', '09:00:00', 1, '早晨参观', 'denied', 2, NOW() - INTERVAL 2 HOUR, '营业时间为9:00-18:00', NOW() - INTERVAL 1 DAY),
(14, CURDATE() + INTERVAL 3 DAY, '19:00:00', '20:00:00', 3, '晚上参观', 'denied', 3, NOW() - INTERVAL 1 DAY, '超出营业时间', NOW() - INTERVAL 2 DAY);

-- 3.4 已取消的预约
INSERT INTO Reservations (visitor_id, visit_date, visit_time_start, visit_time_end, location_id, purpose, status, reviewer_id, review_time, review_comment, created_at) VALUES
(5, CURDATE() + INTERVAL 10 DAY, '10:00:00', '12:00:00', 2, '原计划参观', 'cancelled', NULL, NULL, '访客主动取消', NOW() - INTERVAL 1 DAY);

-- 3.5 已完成的历史预约
INSERT INTO Reservations (visitor_id, visit_date, visit_time_start, visit_time_end, location_id, purpose, status, reviewer_id, review_time, review_comment, created_at, updated_at) VALUES
(7, CURDATE() - INTERVAL 1 DAY, '09:00:00', '11:00:00', 1, '校友返校', 'completed', 2, NOW() - INTERVAL 2 DAY, '已批准', NOW() - INTERVAL 3 DAY, NOW() - INTERVAL 1 DAY),
(8, CURDATE() - INTERVAL 2 DAY, '14:00:00', '16:00:00', 3, '校友座谈', 'completed', 3, NOW() - INTERVAL 3 DAY, '已批准', NOW() - INTERVAL 4 DAY, NOW() - INTERVAL 2 DAY),
(10, CURDATE() - INTERVAL 3 DAY, '10:00:00', '15:00:00', 5, '企业合作会议', 'completed', 1, NOW() - INTERVAL 4 DAY, '重要客户', NOW() - INTERVAL 5 DAY, NOW() - INTERVAL 3 DAY),
(4, CURDATE() - INTERVAL 5 DAY, '09:00:00', '11:00:00', 7, '家长参观图书馆', 'completed', 2, NOW() - INTERVAL 6 DAY, '已批准', NOW() - INTERVAL 7 DAY, NOW() - INTERVAL 5 DAY),
(11, CURDATE() - INTERVAL 7 DAY, '14:00:00', '17:00:00', 10, '企业宣讲', 'completed', 2, NOW() - INTERVAL 8 DAY, '已批准', NOW() - INTERVAL 9 DAY, NOW() - INTERVAL 7 DAY);


-- =========================================================
-- 4. Insert Check-in Data
-- =========================================================

-- Create check-in records for approved and completed reservations
-- Today's reservations (some checked in)
INSERT INTO CheckIns (reservation_id, checkin_time, checkout_time, qr_code, status) VALUES
(1, CONCAT(CURDATE(), ' 08:55:00'), NULL, 'QR00000001', 'checked_in'),
(2, CONCAT(CURDATE(), ' 09:58:00'), NULL, 'QR00000002', 'checked_in'),
(3, NULL, NULL, 'QR00000003', 'not_arrived');

-- Tomorrow's reservations (not checked in)
INSERT INTO CheckIns (reservation_id, checkin_time, checkout_time, qr_code, status) VALUES
(4, NULL, NULL, 'QR00000004', 'not_arrived'),
(5, NULL, NULL, 'QR00000005', 'not_arrived'),
(6, NULL, NULL, 'QR00000006', 'not_arrived');

-- Completed historical reservations (checked in and out)
INSERT INTO CheckIns (reservation_id, checkin_time, checkout_time, qr_code, status) VALUES
(18, CONCAT(CURDATE() - INTERVAL 1 DAY, ' 08:55:00'), CONCAT(CURDATE() - INTERVAL 1 DAY, ' 11:05:00'), 'QR00000018', 'checked_out'),
(19, CONCAT(CURDATE() - INTERVAL 2 DAY, ' 13:58:00'), CONCAT(CURDATE() - INTERVAL 2 DAY, ' 16:10:00'), 'QR00000019', 'checked_out'),
(20, CONCAT(CURDATE() - INTERVAL 3 DAY, ' 10:02:00'), CONCAT(CURDATE() - INTERVAL 3 DAY, ' 15:05:00'), 'QR00000020', 'checked_out'),
(21, CONCAT(CURDATE() - INTERVAL 5 DAY, ' 09:05:00'), CONCAT(CURDATE() - INTERVAL 5 DAY, ' 11:15:00'), 'QR00000021', 'checked_out'),
(22, CONCAT(CURDATE() - INTERVAL 7 DAY, ' 14:10:00'), CONCAT(CURDATE() - INTERVAL 7 DAY, ' 17:05:00'), 'QR00000022', 'checked_out');


-- =========================================================
-- 5. Insert Notification Data
-- =========================================================

INSERT INTO Notifications (user_id, reservation_id, message, type, is_read, created_at) VALUES
-- Notifications received by visitors
(4, 1, CONCAT('Your reservation has been approved! Date: ', CURDATE()), 'approval', TRUE, NOW() - INTERVAL 1 DAY),
(5, 2, CONCAT('Your reservation has been approved! Date: ', CURDATE()), 'approval', TRUE, NOW() - INTERVAL 1 DAY),
(7, 3, CONCAT('Your reservation has been approved! Date: ', CURDATE()), 'approval', FALSE, NOW() - INTERVAL 1 DAY),
(6, 4, '🔔 Visit Reminder: You have a reservation tomorrow, please arrive on time!', 'reminder', FALSE, NOW() - INTERVAL 2 HOUR),
(13, 15, 'Your reservation was not approved. Reason: Business hours are 9:00-18:00', 'denial', FALSE, NOW() - INTERVAL 2 HOUR),

-- Notifications received by admins
(2, 10, 'New reservation pending approval: Undergraduate program inquiry', 'system', FALSE, NOW() - INTERVAL 3 HOUR),
(2, 11, 'New reservation pending approval: Campus visit', 'system', FALSE, NOW() - INTERVAL 5 HOUR),
(3, 12, 'New reservation pending approval: Visit teacher', 'system', TRUE, NOW() - INTERVAL 1 DAY);


-- =========================================================
-- 6. Insert Audit Log Data
-- =========================================================

INSERT INTO AuditLogs (reservation_id, operator_id, action, old_status, new_status, details, ip_address, timestamp) VALUES
-- Create operations
(1, 4, 'create', NULL, 'pending', 'Reservation created: Parent campus visit', '192.168.1.100', NOW() - INTERVAL 2 DAY),
(2, 5, 'create', NULL, 'pending', 'Reservation created: Parent admission inquiry', '192.168.1.101', NOW() - INTERVAL 2 DAY),

-- Approval operations
(1, 2, 'approve', 'pending', 'approved', 'Approved', '192.168.1.10', NOW() - INTERVAL 1 DAY),
(2, 2, 'approve', 'pending', 'approved', 'Approved', '192.168.1.10', NOW() - INTERVAL 1 DAY),
(3, 3, 'approve', 'pending', 'approved', 'Approved', '192.168.1.11', NOW() - INTERVAL 1 DAY),

-- Denial operations
(15, 2, 'deny', 'pending', 'denied', 'Outside business hours', '192.168.1.10', NOW() - INTERVAL 2 HOUR),
(16, 3, 'deny', 'pending', 'denied', 'Outside business hours', '192.168.1.11', NOW() - INTERVAL 1 DAY),

-- Cancellation operations
(17, 5, 'cancel', 'pending', 'cancelled', 'Visitor voluntarily cancelled', '192.168.1.101', NOW() - INTERVAL 1 DAY),

-- Completion operations
(18, 4, 'update', 'approved', 'completed', 'Visit completed', '192.168.1.100', NOW() - INTERVAL 1 DAY);


-- =========================================================
-- 7. Insert Blacklist Data
-- =========================================================

INSERT INTO Blacklist (user_id, reason, banned_by, banned_at, ban_until, is_active) VALUES
(16, 'Multiple no-shows (3 times)', 1, NOW() - INTERVAL 7 DAY, NOW() + INTERVAL 30 DAY, TRUE);


-- =========================================================
-- 8. Insert System Configuration
-- =========================================================

INSERT INTO SystemConfig (config_key, config_value, description) VALUES
('business_start_time', '09:00:00', 'Business start time'),
('business_end_time', '18:00:00', 'Business end time'),
('max_advance_days', '30', 'Maximum advance booking days'),
('max_duration_hours', '4', 'Maximum duration per reservation (hours)'),
('max_daily_reservations', '2', 'Maximum reservations per person per day'),
('auto_approve', 'false', 'Auto-approve reservations'),
('reminder_hours_before', '24', 'Hours before visit to send reminder')
ON DUPLICATE KEY UPDATE config_value = VALUES(config_value);


-- =========================================================
-- Data Validation Queries
-- =========================================================

-- Count rows in each table
SELECT 'Users' AS table_name, COUNT(*) AS row_count FROM Users
UNION ALL
SELECT 'Locations', COUNT(*) FROM Locations
UNION ALL
SELECT 'Reservations', COUNT(*) FROM Reservations
UNION ALL
SELECT 'CheckIns', COUNT(*) FROM CheckIns
UNION ALL
SELECT 'Notifications', COUNT(*) FROM Notifications
UNION ALL
SELECT 'AuditLogs', COUNT(*) FROM AuditLogs
UNION ALL
SELECT 'Blacklist', COUNT(*) FROM Blacklist
UNION ALL
SELECT 'SystemConfig', COUNT(*) FROM SystemConfig;

-- Reservations by status
SELECT 
    status,
    COUNT(*) AS count,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM Reservations), 2) AS percentage
FROM Reservations
GROUP BY status;

-- Today's visitor statistics
SELECT 
    COUNT(*) AS today_total,
    SUM(CASE WHEN status = 'approved' THEN 1 ELSE 0 END) AS today_approved
FROM Reservations
WHERE visit_date = CURDATE();

SELECT '✅ Test data inserted successfully!' AS Status;
SELECT '📊 Data Statistics: 16 users, 11 locations, 22 reservations' AS Info;

-- =========================================================
-- Test Data Summary:
--
-- Users:
-- - 3 admins/staff members
-- - 13 visitors (parents, alumni, corporate partners, temporary visitors)
-- - 1 blacklisted user
--
-- Locations:
-- - 11 main visiting locations (Daoyuan Building, Teaching Building, Conference Building, Library, Gymnasium, Research Building, Potato Tower, Yifu College, Upper Campus, Music Academy, Medical School)
-- - 9 available, 2 unavailable (Upper Campus, Medical School temporarily closed)
-- - Open hours: Weekends only (Saturday, Sunday) 09:00-18:00
--
-- Reservations: (22 total)
-- - Today: 3 approved
-- - Future: 6 approved, 5 pending
-- - Historical: 5 completed, 2 denied, 1 cancelled
-- - Status distribution: 9 approved, 5 pending, 2 denied, 1 cancelled, 5 completed
--
-- Check-ins:
-- - Today: 2 checked in, 1 not arrived
-- - Historical: 5 completed check-ins and check-outs
--
-- This data can be used for:
-- - Functional testing
-- - System demonstration
-- - Stress testing
-- - Report generation
-- =========================================================

