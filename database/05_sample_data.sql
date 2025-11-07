-- =========================================================
-- CUHK(SZ) 访客管理系统 - 测试数据脚本
-- 版本: 1.0
-- 日期: 2025-10-30
-- 用途：插入测试数据，用于开发和演示
-- =========================================================

USE visitor_management;

-- 清空所有表数据（谨慎使用！）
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
-- 1. 插入用户数据
-- =========================================================

-- 管理员账户 (密码: admin123 / staff123，使用bcrypt哈希)
INSERT INTO Users (username, password_hash, email, phone, role, affiliation, status) VALUES
('admin', '$2b$12$nJOx9T92MEAh5Dzy49RBTOHnuaEguCBKFZmASSr40/Pgy757PzuwW', 'admin@cuhk.edu.cn', '13800138000', 'admin', 'CUHK(SZ)', 'active'),
('staff_wang', '$2b$12$pN.yg7p.0qUIrYvO0XHxmOneSRv3/7vHG46c2JM4irfRSDjqFiKZe', 'wang.staff@cuhk.edu.cn', '13800138001', 'staff', 'CUHK(SZ)', 'active'),
('staff_li', '$2b$12$pN.yg7p.0qUIrYvO0XHxmOneSRv3/7vHG46c2JM4irfRSDjqFiKZe', 'li.staff@cuhk.edu.cn', '13800138002', 'staff', 'CUHK(SZ)', 'active');

-- 访客账户（不同类型）(密码: visitor123，使用bcrypt哈希)
INSERT INTO Users (username, password_hash, email, phone, role, affiliation, status) VALUES
-- 家长
('zhang_parent', '$2b$12$SHJuTV0mZvWi3W/O/e6Q7.4j0eR2JVP4GnC2JrHMpPxHwhRM9hK1y', 'zhang.parent@gmail.com', '13900139001', 'visitor', '家长', 'active'),
('liu_parent', '$2b$12$SHJuTV0mZvWi3W/O/e6Q7.4j0eR2JVP4GnC2JrHMpPxHwhRM9hK1y', 'liu.parent@gmail.com', '13900139002', 'visitor', '家长', 'active'),
('wang_parent', '$2b$12$SHJuTV0mZvWi3W/O/e6Q7.4j0eR2JVP4GnC2JrHMpPxHwhRM9hK1y', 'wang.parent@163.com', '13900139003', 'visitor', '家长', 'active'),

-- 校友
('chen_alumni', '$2b$12$SHJuTV0mZvWi3W/O/e6Q7.4j0eR2JVP4GnC2JrHMpPxHwhRM9hK1y', 'chen.alumni@alumni.cuhk.edu.cn', '13900139004', 'visitor', '校友', 'active'),
('li_alumni', '$2b$12$SHJuTV0mZvWi3W/O/e6Q7.4j0eR2JVP4GnC2JrHMpPxHwhRM9hK1y', 'li.alumni@alumni.cuhk.edu.cn', '13900139005', 'visitor', '校友', 'active'),
('zhao_alumni', '$2b$12$SHJuTV0mZvWi3W/O/e6Q7.4j0eR2JVP4GnC2JrHMpPxHwhRM9hK1y', 'zhao.alumni@gmail.com', '13900139006', 'visitor', '校友', 'active'),

-- 企业合作伙伴
('tencent_rep', '$2b$12$SHJuTV0mZvWi3W/O/e6Q7.4j0eR2JVP4GnC2JrHMpPxHwhRM9hK1y', 'partner@tencent.com', '13900139007', 'visitor', '腾讯', 'active'),
('huawei_rep', '$2b$12$SHJuTV0mZvWi3W/O/e6Q7.4j0eR2JVP4GnC2JrHMpPxHwhRM9hK1y', 'partner@huawei.com', '13900139008', 'visitor', '华为', 'active'),
('alibaba_rep', '$2b$12$SHJuTV0mZvWi3W/O/e6Q7.4j0eR2JVP4GnC2JrHMpPxHwhRM9hK1y', 'partner@alibaba.com', '13900139009', 'visitor', '阿里巴巴', 'active'),

-- 临时访客
('temp_visitor1', '$2b$12$SHJuTV0mZvWi3W/O/e6Q7.4j0eR2JVP4GnC2JrHMpPxHwhRM9hK1y', 'visitor1@example.com', '13900139010', 'visitor', '其他', 'active'),
('temp_visitor2', '$2b$12$SHJuTV0mZvWi3W/O/e6Q7.4j0eR2JVP4GnC2JrHMpPxHwhRM9hK1y', 'visitor2@example.com', '13900139011', 'visitor', '其他', 'active'),
('temp_visitor3', '$2b$12$SHJuTV0mZvWi3W/O/e6Q7.4j0eR2JVP4GnC2JrHMpPxHwhRM9hK1y', 'visitor3@example.com', '13900139012', 'visitor', '其他', 'active'),

-- 问题用户（用于测试黑名单）
('problem_user', '$2b$12$SHJuTV0mZvWi3W/O/e6Q7.4j0eR2JVP4GnC2JrHMpPxHwhRM9hK1y', 'problem@example.com', '13900139099', 'visitor', '其他', 'active');


-- =========================================================
-- 2. 插入地点数据
-- =========================================================

INSERT INTO Locations (location_name, building, floor, capacity, description, is_available) VALUES
-- 主要访问地点（11个）
('道远楼', '道远楼', NULL, 50, '道远楼访问区域，主要用于学术活动和会议', TRUE),
('教学楼', '教学楼', NULL, 100, '教学楼访问区域，可参观教室和公共区域', TRUE),
('会议楼', '会议楼', NULL, 80, '会议楼访问区域，主要用于商务洽谈和会议', TRUE),
('图书馆', '图书馆', NULL, 150, '图书馆访问区域，开放参观和阅览', TRUE),
('体育馆', '体育馆', NULL, 200, '体育馆访问区域，可参观体育设施', TRUE),
('科研楼', '科研楼', NULL, 30, '科研楼访问区域，需预约参观实验室和科研展示', TRUE),
('薯塔', '薯塔', NULL, 100, '薯塔访问区域，学生生活和活动中心', TRUE),
('逸夫书院', '逸夫书院', NULL, 80, '逸夫书院访问区域，学生宿舍和活动空间', TRUE),
('上园', '上园', NULL, 120, '上园区域，暂时不对外开放', FALSE),
('音乐学院', '音乐学院', NULL, 60, '音乐学院访问区域，可参观音乐厅和排练室', TRUE),
('医学院', '医学院', NULL, 50, '医学院访问区域，暂时不对外开放', FALSE);


-- =========================================================
-- 3. 插入预约数据（多种状态）
-- =========================================================

-- 3.1 已批准的预约（今天和未来）
INSERT INTO Reservations (visitor_id, visit_date, visit_time_start, visit_time_end, location_id, purpose, status, reviewer_id, review_time, review_comment, created_at) VALUES
-- 今天的预约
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
-- 4. 插入签到数据
-- =========================================================

-- 为已批准和已完成的预约创建签到记录
-- 今天的预约（部分已签到）
INSERT INTO CheckIns (reservation_id, checkin_time, checkout_time, qr_code, status) VALUES
(1, CONCAT(CURDATE(), ' 08:55:00'), NULL, 'QR00000001', 'checked_in'),
(2, CONCAT(CURDATE(), ' 09:58:00'), NULL, 'QR00000002', 'checked_in'),
(3, NULL, NULL, 'QR00000003', 'not_arrived');

-- 明天的预约（未签到）
INSERT INTO CheckIns (reservation_id, checkin_time, checkout_time, qr_code, status) VALUES
(4, NULL, NULL, 'QR00000004', 'not_arrived'),
(5, NULL, NULL, 'QR00000005', 'not_arrived'),
(6, NULL, NULL, 'QR00000006', 'not_arrived');

-- 已完成的历史预约（已签到签出）
INSERT INTO CheckIns (reservation_id, checkin_time, checkout_time, qr_code, status) VALUES
(18, CONCAT(CURDATE() - INTERVAL 1 DAY, ' 08:55:00'), CONCAT(CURDATE() - INTERVAL 1 DAY, ' 11:05:00'), 'QR00000018', 'checked_out'),
(19, CONCAT(CURDATE() - INTERVAL 2 DAY, ' 13:58:00'), CONCAT(CURDATE() - INTERVAL 2 DAY, ' 16:10:00'), 'QR00000019', 'checked_out'),
(20, CONCAT(CURDATE() - INTERVAL 3 DAY, ' 10:02:00'), CONCAT(CURDATE() - INTERVAL 3 DAY, ' 15:05:00'), 'QR00000020', 'checked_out'),
(21, CONCAT(CURDATE() - INTERVAL 5 DAY, ' 09:05:00'), CONCAT(CURDATE() - INTERVAL 5 DAY, ' 11:15:00'), 'QR00000021', 'checked_out'),
(22, CONCAT(CURDATE() - INTERVAL 7 DAY, ' 14:10:00'), CONCAT(CURDATE() - INTERVAL 7 DAY, ' 17:05:00'), 'QR00000022', 'checked_out');


-- =========================================================
-- 5. 插入通知数据
-- =========================================================

INSERT INTO Notifications (user_id, reservation_id, message, type, is_read, created_at) VALUES
-- 访客收到的通知
(4, 1, CONCAT('您的预约已通过审批！预约日期：', CURDATE()), 'approval', TRUE, NOW() - INTERVAL 1 DAY),
(5, 2, CONCAT('您的预约已通过审批！预约日期：', CURDATE()), 'approval', TRUE, NOW() - INTERVAL 1 DAY),
(7, 3, CONCAT('您的预约已通过审批！预约日期：', CURDATE()), 'approval', FALSE, NOW() - INTERVAL 1 DAY),
(6, 4, '🔔 访问提醒：您预约明天访问，请准时到达！', 'reminder', FALSE, NOW() - INTERVAL 2 HOUR),
(13, 15, '您的预约未通过审批。原因：营业时间为9:00-18:00', 'denial', FALSE, NOW() - INTERVAL 2 HOUR),

-- 管理员收到的通知
(2, 10, '新的预约待审批：了解本科专业设置', 'system', FALSE, NOW() - INTERVAL 3 HOUR),
(2, 11, '新的预约待审批：参观校园环境', 'system', FALSE, NOW() - INTERVAL 5 HOUR),
(3, 12, '新的预约待审批：拜访老师', 'system', TRUE, NOW() - INTERVAL 1 DAY);


-- =========================================================
-- 6. 插入审计日志
-- =========================================================

INSERT INTO AuditLogs (reservation_id, operator_id, action, old_status, new_status, details, ip_address, timestamp) VALUES
-- 创建操作
(1, 4, 'create', NULL, 'pending', '创建预约：家长参观校园', '192.168.1.100', NOW() - INTERVAL 2 DAY),
(2, 5, 'create', NULL, 'pending', '创建预约：家长了解招生信息', '192.168.1.101', NOW() - INTERVAL 2 DAY),

-- 审批操作
(1, 2, 'approve', 'pending', 'approved', '审批通过', '192.168.1.10', NOW() - INTERVAL 1 DAY),
(2, 2, 'approve', 'pending', 'approved', '审批通过', '192.168.1.10', NOW() - INTERVAL 1 DAY),
(3, 3, 'approve', 'pending', 'approved', '审批通过', '192.168.1.11', NOW() - INTERVAL 1 DAY),

-- 拒绝操作
(15, 2, 'deny', 'pending', 'denied', '超出营业时间', '192.168.1.10', NOW() - INTERVAL 2 HOUR),
(16, 3, 'deny', 'pending', 'denied', '超出营业时间', '192.168.1.11', NOW() - INTERVAL 1 DAY),

-- 取消操作
(17, 5, 'cancel', 'pending', 'cancelled', '访客主动取消', '192.168.1.101', NOW() - INTERVAL 1 DAY),

-- 完成操作
(18, 4, 'update', 'approved', 'completed', '访问完成', '192.168.1.100', NOW() - INTERVAL 1 DAY);


-- =========================================================
-- 7. 插入黑名单数据
-- =========================================================

INSERT INTO Blacklist (user_id, reason, banned_by, banned_at, ban_until, is_active) VALUES
(16, '多次预约未到场（no-show 3次）', 1, NOW() - INTERVAL 7 DAY, NOW() + INTERVAL 30 DAY, TRUE);


-- =========================================================
-- 8. 插入系统配置
-- =========================================================

INSERT INTO SystemConfig (config_key, config_value, description) VALUES
('business_start_time', '09:00:00', '营业开始时间'),
('business_end_time', '18:00:00', '营业结束时间'),
('max_advance_days', '30', '最多提前预约天数'),
('max_duration_hours', '4', '单次预约最长时长（小时）'),
('max_daily_reservations', '2', '每人每天最多预约次数'),
('auto_approve', 'false', '是否自动审批'),
('reminder_hours_before', '24', '访问前多少小时提醒')
ON DUPLICATE KEY UPDATE config_value = VALUES(config_value);


-- =========================================================
-- 数据验证查询
-- =========================================================

-- 统计各表数据量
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

-- 按状态统计预约
SELECT 
    status,
    COUNT(*) AS count,
    ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM Reservations), 2) AS percentage
FROM Reservations
GROUP BY status;

-- 今日访客统计
SELECT 
    COUNT(*) AS today_total,
    SUM(CASE WHEN status = 'approved' THEN 1 ELSE 0 END) AS today_approved
FROM Reservations
WHERE visit_date = CURDATE();

SELECT '✅ 测试数据插入成功！' AS Status;
SELECT '📊 数据统计：16个用户，11个地点，22个预约' AS Info;

-- =========================================================
-- 测试数据说明：
--
-- 用户：
-- - 3个管理员/工作人员
-- - 13个访客（家长、校友、企业合作伙伴、临时访客）
-- - 1个黑名单用户
--
-- 地点：
-- - 11个主要访问地点（道远楼、教学楼、会议楼、图书馆、体育馆、科研楼、薯塔、逸夫书院、上园、音乐学院、医学院）
-- - 9个可用，2个不可用（上园、医学院暂时关闭）
-- - 开放时间：仅公休日（周六、周日）09:00-18:00
--
-- 预约：（共22个）
-- - 今天：3个已批准
-- - 未来：6个已批准，5个待审批
-- - 历史：5个已完成，2个已拒绝，1个已取消
-- - 按状态分布：9个approved，5个pending，2个denied，1个cancelled，5个completed
--
-- 签到：
-- - 今天：2个已签到，1个未到
-- - 历史：5个已完成签到签出
--
-- 这些数据可以用于：
-- - 功能测试
-- - 演示系统
-- - 压力测试
-- - 报表生成
-- =========================================================

