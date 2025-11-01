-- =========================================================
-- CUHK(SZ) 访客管理系统 - 存储过程脚本
-- 版本: 1.0
-- 日期: 2025-10-30
-- 用途：封装复杂业务逻辑，提高性能和可维护性
-- =========================================================

USE visitor_management;

-- 删除已存在的存储过程
DROP PROCEDURE IF EXISTS sp_batch_approve_reservations;
DROP PROCEDURE IF EXISTS sp_batch_deny_reservations;
DROP PROCEDURE IF EXISTS sp_generate_visitor_report;
DROP PROCEDURE IF EXISTS sp_generate_location_report;
DROP PROCEDURE IF EXISTS sp_check_time_conflict;
DROP PROCEDURE IF EXISTS sp_cancel_overdue_reservations;
DROP PROCEDURE IF EXISTS sp_send_reminder_notifications;
DROP PROCEDURE IF EXISTS sp_get_user_reservation_history;
DROP PROCEDURE IF EXISTS sp_get_pending_approvals;
DROP PROCEDURE IF EXISTS sp_visitor_checkin;
DROP PROCEDURE IF EXISTS sp_visitor_checkout;

-- =========================================================
-- 存储过程1：批量审批预约
-- 用途：管理员批量审批多个预约
-- 参数：
--   - p_admin_id: 管理员ID
--   - p_reservation_ids: 预约ID列表（逗号分隔，如'1,2,3'）
--   - p_comment: 审批备注
-- =========================================================

DELIMITER //

CREATE PROCEDURE sp_batch_approve_reservations(
    IN p_admin_id INT,
    IN p_reservation_ids VARCHAR(1000),
    IN p_comment TEXT
)
BEGIN
    DECLARE v_finished INT DEFAULT 0;
    DECLARE v_reservation_id INT;
    DECLARE v_cursor CURSOR FOR 
        SELECT reservation_id 
        FROM Reservations 
        WHERE FIND_IN_SET(reservation_id, p_reservation_ids) > 0
          AND status = 'pending';
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_finished = 1;
    
    -- 开启事务
    START TRANSACTION;
    
    OPEN v_cursor;
    
    batch_loop: LOOP
        FETCH v_cursor INTO v_reservation_id;
        
        IF v_finished = 1 THEN
            LEAVE batch_loop;
        END IF;
        
        -- 更新预约状态
        UPDATE Reservations
        SET status = 'approved',
            reviewer_id = p_admin_id,
            review_time = NOW(),
            review_comment = COALESCE(p_comment, '批量审批通过')
        WHERE reservation_id = v_reservation_id;
        
    END LOOP;
    
    CLOSE v_cursor;
    
    -- 提交事务
    COMMIT;
    
    SELECT CONCAT('✅ 成功审批 ', ROW_COUNT(), ' 个预约') AS Result;
END//

DELIMITER ;


-- =========================================================
-- 存储过程2：批量拒绝预约
-- 用途：管理员批量拒绝多个预约
-- =========================================================

DELIMITER //

CREATE PROCEDURE sp_batch_deny_reservations(
    IN p_admin_id INT,
    IN p_reservation_ids VARCHAR(1000),
    IN p_reason TEXT
)
BEGIN
    DECLARE v_finished INT DEFAULT 0;
    DECLARE v_reservation_id INT;
    DECLARE v_cursor CURSOR FOR 
        SELECT reservation_id 
        FROM Reservations 
        WHERE FIND_IN_SET(reservation_id, p_reservation_ids) > 0
          AND status = 'pending';
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_finished = 1;
    
    START TRANSACTION;
    
    OPEN v_cursor;
    
    batch_loop: LOOP
        FETCH v_cursor INTO v_reservation_id;
        
        IF v_finished = 1 THEN
            LEAVE batch_loop;
        END IF;
        
        UPDATE Reservations
        SET status = 'denied',
            reviewer_id = p_admin_id,
            review_time = NOW(),
            review_comment = COALESCE(p_reason, '批量拒绝')
        WHERE reservation_id = v_reservation_id;
        
    END LOOP;
    
    CLOSE v_cursor;
    COMMIT;
    
    SELECT CONCAT('❌ 成功拒绝 ', ROW_COUNT(), ' 个预约') AS Result;
END//

DELIMITER ;


-- =========================================================
-- 存储过程3：生成访客统计报表
-- 用途：生成指定日期范围的访客统计数据
-- 参数：
--   - p_start_date: 开始日期
--   - p_end_date: 结束日期
-- =========================================================

DELIMITER //

CREATE PROCEDURE sp_generate_visitor_report(
    IN p_start_date DATE,
    IN p_end_date DATE
)
BEGIN
    SELECT 
        -- 基础统计
        COUNT(r.reservation_id) AS total_reservations,
        COUNT(DISTINCT r.visitor_id) AS unique_visitors,
        
        -- 按状态分组
        SUM(CASE WHEN r.status = 'pending' THEN 1 ELSE 0 END) AS pending_count,
        SUM(CASE WHEN r.status = 'approved' THEN 1 ELSE 0 END) AS approved_count,
        SUM(CASE WHEN r.status = 'denied' THEN 1 ELSE 0 END) AS denied_count,
        SUM(CASE WHEN r.status = 'completed' THEN 1 ELSE 0 END) AS completed_count,
        SUM(CASE WHEN r.status = 'cancelled' THEN 1 ELSE 0 END) AS cancelled_count,
        
        -- 审批率
        ROUND(
            SUM(CASE WHEN r.status = 'approved' THEN 1 ELSE 0 END) * 100.0 / 
            NULLIF(COUNT(r.reservation_id), 0), 
            2
        ) AS approval_rate_percent,
        
        -- 完成率
        ROUND(
            SUM(CASE WHEN r.status = 'completed' THEN 1 ELSE 0 END) * 100.0 / 
            NULLIF(SUM(CASE WHEN r.status = 'approved' THEN 1 ELSE 0 END), 0), 
            2
        ) AS completion_rate_percent,
        
        -- 平均审批时间（小时）
        ROUND(
            AVG(TIMESTAMPDIFF(HOUR, r.created_at, r.review_time)), 
            2
        ) AS avg_review_hours
        
    FROM Reservations r
    WHERE r.visit_date BETWEEN p_start_date AND p_end_date;
    
    -- 按日期统计
    SELECT 
        r.visit_date,
        COUNT(r.reservation_id) AS daily_total,
        SUM(CASE WHEN r.status = 'approved' THEN 1 ELSE 0 END) AS daily_approved,
        SUM(CASE WHEN r.status = 'completed' THEN 1 ELSE 0 END) AS daily_completed
    FROM Reservations r
    WHERE r.visit_date BETWEEN p_start_date AND p_end_date
    GROUP BY r.visit_date
    ORDER BY r.visit_date;
    
    -- 按访客类型统计
    SELECT 
        COALESCE(u.affiliation, '未分类') AS visitor_type,
        COUNT(r.reservation_id) AS reservation_count,
        COUNT(DISTINCT r.visitor_id) AS unique_visitors
    FROM Reservations r
    JOIN Users u ON r.visitor_id = u.user_id
    WHERE r.visit_date BETWEEN p_start_date AND p_end_date
    GROUP BY u.affiliation
    ORDER BY reservation_count DESC;
END//

DELIMITER ;


-- =========================================================
-- 存储过程4：生成地点使用报表
-- 用途：分析各地点的使用情况和热度
-- =========================================================

DELIMITER //

CREATE PROCEDURE sp_generate_location_report(
    IN p_start_date DATE,
    IN p_end_date DATE
)
BEGIN
    SELECT 
        l.location_id,
        l.location_name,
        l.building,
        l.capacity,
        
        -- 预约统计
        COUNT(r.reservation_id) AS total_reservations,
        SUM(CASE WHEN r.status = 'approved' THEN 1 ELSE 0 END) AS approved_count,
        SUM(CASE WHEN r.status = 'completed' THEN 1 ELSE 0 END) AS completed_count,
        
        -- 使用率
        ROUND(
            SUM(CASE WHEN r.status = 'completed' THEN 1 ELSE 0 END) * 100.0 / 
            NULLIF(COUNT(r.reservation_id), 0), 
            2
        ) AS utilization_rate_percent,
        
        -- 平均每天预约数
        ROUND(
            COUNT(r.reservation_id) * 1.0 / 
            NULLIF(DATEDIFF(p_end_date, p_start_date) + 1, 0),
            2
        ) AS avg_daily_reservations,
        
        -- 热度排名（按完成的预约数）
        RANK() OVER (ORDER BY SUM(CASE WHEN r.status = 'completed' THEN 1 ELSE 0 END) DESC) AS popularity_rank
        
    FROM Locations l
    LEFT JOIN Reservations r ON l.location_id = r.location_id
        AND r.visit_date BETWEEN p_start_date AND p_end_date
    GROUP BY l.location_id, l.location_name, l.building, l.capacity
    ORDER BY approved_count DESC;
END//

DELIMITER ;


-- =========================================================
-- 存储过程5：检查时间冲突
-- 用途：检查指定预约是否与其他预约有时间冲突
-- 返回：冲突的预约数量
-- =========================================================

DELIMITER //

CREATE PROCEDURE sp_check_time_conflict(
    IN p_location_id INT,
    IN p_visit_date DATE,
    IN p_start_time TIME,
    IN p_end_time TIME,
    IN p_exclude_reservation_id INT,
    OUT p_conflict_count INT
)
BEGIN
    SELECT COUNT(*) INTO p_conflict_count
    FROM Reservations
    WHERE location_id = p_location_id
      AND visit_date = p_visit_date
      AND status IN ('pending', 'approved')
      AND reservation_id != COALESCE(p_exclude_reservation_id, 0)
      AND (
          -- 时间段重叠检测
          (p_start_time < visit_time_end AND p_end_time > visit_time_start)
      );
END//

DELIMITER ;


-- =========================================================
-- 存储过程6：自动取消逾期未签到的预约
-- 用途：定期任务，取消已过访问时间但未签到的预约
-- =========================================================

DELIMITER //

CREATE PROCEDURE sp_cancel_overdue_reservations()
BEGIN
    DECLARE v_cancelled_count INT;
    
    START TRANSACTION;
    
    -- 取消逾期预约（访问日期已过且未签到）
    UPDATE Reservations r
    LEFT JOIN CheckIns c ON r.reservation_id = c.reservation_id
    SET r.status = 'cancelled',
        r.review_comment = '系统自动取消：逾期未签到'
    WHERE r.status = 'approved'
      AND r.visit_date < CURDATE()
      AND (c.status IS NULL OR c.status = 'not_arrived');
    
    SET v_cancelled_count = ROW_COUNT();
    
    -- 发送通知给受影响的用户
    INSERT INTO Notifications (user_id, reservation_id, message, type)
    SELECT 
        r.visitor_id,
        r.reservation_id,
        CONCAT('您的预约已被系统自动取消（逾期未签到）。预约日期：', r.visit_date),
        'system'
    FROM Reservations r
    WHERE r.status = 'cancelled'
      AND r.review_comment = '系统自动取消：逾期未签到';
    
    COMMIT;
    
    SELECT CONCAT('✅ 自动取消了 ', v_cancelled_count, ' 个逾期预约') AS Result;
END//

DELIMITER ;


-- =========================================================
-- 存储过程7：发送访问提醒通知
-- 用途：提前24小时提醒访客即将到访
-- =========================================================

DELIMITER //

CREATE PROCEDURE sp_send_reminder_notifications()
BEGIN
    DECLARE v_reminder_count INT;
    
    -- 获取明天要访问的已批准预约
    INSERT INTO Notifications (user_id, reservation_id, message, type)
    SELECT 
        r.visitor_id,
        r.reservation_id,
        CONCAT(
            '🔔 访问提醒：您预约明天 ', r.visit_date, ' ',
            r.visit_time_start, ' - ', r.visit_time_end, ' 访问。',
            '\n地点ID：', r.location_id,
            '\n请准时到达！'
        ),
        'reminder'
    FROM Reservations r
    WHERE r.status = 'approved'
      AND r.visit_date = DATE_ADD(CURDATE(), INTERVAL 1 DAY)
      AND NOT EXISTS (
          -- 避免重复发送
          SELECT 1 FROM Notifications n
          WHERE n.reservation_id = r.reservation_id
            AND n.type = 'reminder'
            AND DATE(n.created_at) = CURDATE()
      );
    
    SET v_reminder_count = ROW_COUNT();
    
    SELECT CONCAT('📧 发送了 ', v_reminder_count, ' 条提醒通知') AS Result;
END//

DELIMITER ;


-- =========================================================
-- 存储过程8：获取用户预约历史
-- 用途：查询用户的所有预约记录（带详细信息）
-- =========================================================

DELIMITER //

CREATE PROCEDURE sp_get_user_reservation_history(
    IN p_user_id INT,
    IN p_limit INT,
    IN p_offset INT
)
BEGIN
    SELECT 
        r.reservation_id,
        r.visit_date,
        r.visit_time_start,
        r.visit_time_end,
        l.location_name,
        l.building,
        r.purpose,
        r.status,
        r.review_comment,
        r.created_at,
        COALESCE(reviewer.username, 'N/A') AS reviewer_name,
        c.status AS checkin_status,
        c.checkin_time,
        c.checkout_time
    FROM Reservations r
    JOIN Locations l ON r.location_id = l.location_id
    LEFT JOIN Users reviewer ON r.reviewer_id = reviewer.user_id
    LEFT JOIN CheckIns c ON r.reservation_id = c.reservation_id
    WHERE r.visitor_id = p_user_id
    ORDER BY r.created_at DESC
    LIMIT p_limit OFFSET p_offset;
    
    -- 返回总数
    SELECT COUNT(*) AS total_count
    FROM Reservations
    WHERE visitor_id = p_user_id;
END//

DELIMITER ;


-- =========================================================
-- 存储过程9：获取待审批列表
-- 用途：管理员查看所有待审批的预约（按紧急程度排序）
-- =========================================================

DELIMITER //

CREATE PROCEDURE sp_get_pending_approvals(
    IN p_limit INT,
    IN p_offset INT
)
BEGIN
    SELECT 
        r.reservation_id,
        u.username AS visitor_name,
        u.email,
        u.phone,
        u.affiliation,
        r.visit_date,
        r.visit_time_start,
        r.visit_time_end,
        l.location_name,
        l.building,
        r.purpose,
        r.created_at,
        DATEDIFF(r.visit_date, CURDATE()) AS days_until_visit,
        
        -- 紧急程度（距离访问日期越近越紧急）
        CASE 
            WHEN DATEDIFF(r.visit_date, CURDATE()) <= 1 THEN '紧急'
            WHEN DATEDIFF(r.visit_date, CURDATE()) <= 3 THEN '较急'
            ELSE '正常'
        END AS urgency_level
        
    FROM Reservations r
    JOIN Users u ON r.visitor_id = u.user_id
    JOIN Locations l ON r.location_id = l.location_id
    WHERE r.status = 'pending'
    ORDER BY 
        DATEDIFF(r.visit_date, CURDATE()) ASC,  -- 按访问日期排序
        r.created_at ASC  -- 同一天的按提交时间排序
    LIMIT p_limit OFFSET p_offset;
    
    -- 返回总数
    SELECT COUNT(*) AS total_pending
    FROM Reservations
    WHERE status = 'pending';
END//

DELIMITER ;


-- =========================================================
-- 存储过程10：访客签到
-- 用途：处理访客签到逻辑，包含验证
-- =========================================================

DELIMITER //

CREATE PROCEDURE sp_visitor_checkin(
    IN p_reservation_id INT,
    OUT p_result_code INT,
    OUT p_result_message VARCHAR(255)
)
BEGIN
    DECLARE v_reservation_status VARCHAR(20);
    DECLARE v_visit_date DATE;
    DECLARE v_checkin_status VARCHAR(20);
    
    -- 初始化返回值
    SET p_result_code = 0;
    SET p_result_message = 'Success';
    
    START TRANSACTION;
    
    -- 检查预约是否存在并获取信息
    SELECT r.status, r.visit_date, c.status
    INTO v_reservation_status, v_visit_date, v_checkin_status
    FROM Reservations r
    LEFT JOIN CheckIns c ON r.reservation_id = c.reservation_id
    WHERE r.reservation_id = p_reservation_id;
    
    -- 验证1：预约是否已批准
    IF v_reservation_status != 'approved' THEN
        SET p_result_code = 1;
        SET p_result_message = '预约未批准，无法签到';
        ROLLBACK;
        
    -- 验证2：是否在预约当天
    ELSEIF v_visit_date != CURDATE() THEN
        SET p_result_code = 2;
        SET p_result_message = '只能在预约当天签到';
        ROLLBACK;
        
    -- 验证3：是否已经签到
    ELSEIF v_checkin_status = 'checked_in' OR v_checkin_status = 'checked_out' THEN
        SET p_result_code = 3;
        SET p_result_message = '已经签到过了';
        ROLLBACK;
        
    ELSE
        -- 执行签到
        UPDATE CheckIns
        SET status = 'checked_in',
            checkin_time = NOW()
        WHERE reservation_id = p_reservation_id;
        
        COMMIT;
        SET p_result_message = '✅ 签到成功';
    END IF;
    
END//

DELIMITER ;


-- =========================================================
-- 存储过程11：访客签出
-- 用途：处理访客签出逻辑
-- =========================================================

DELIMITER //

CREATE PROCEDURE sp_visitor_checkout(
    IN p_reservation_id INT,
    OUT p_result_code INT,
    OUT p_result_message VARCHAR(255)
)
BEGIN
    DECLARE v_checkin_status VARCHAR(20);
    
    SET p_result_code = 0;
    SET p_result_message = 'Success';
    
    START TRANSACTION;
    
    SELECT status INTO v_checkin_status
    FROM CheckIns
    WHERE reservation_id = p_reservation_id;
    
    IF v_checkin_status != 'checked_in' THEN
        SET p_result_code = 1;
        SET p_result_message = '请先签到';
        ROLLBACK;
    ELSE
        UPDATE CheckIns
        SET status = 'checked_out',
            checkout_time = NOW()
        WHERE reservation_id = p_reservation_id;
        
        COMMIT;
        SET p_result_message = '✅ 签出成功，感谢您的到访！';
    END IF;
    
END//

DELIMITER ;


-- =========================================================
-- 查看所有存储过程
-- =========================================================

SHOW PROCEDURE STATUS WHERE Db = 'visitor_management';

SELECT '✅ 存储过程创建成功！' AS Status;
SELECT '📦 共创建11个存储过程，封装核心业务逻辑' AS Info;

-- =========================================================
-- 存储过程使用示例：
--
-- 1. 批量审批：
--    CALL sp_batch_approve_reservations(1, '1,2,3', '批量通过');
--
-- 2. 生成报表：
--    CALL sp_generate_visitor_report('2025-01-01', '2025-12-31');
--
-- 3. 检查冲突：
--    CALL sp_check_time_conflict(1, '2025-11-01', '10:00', '12:00', NULL, @count);
--    SELECT @count;
--
-- 4. 访客签到：
--    CALL sp_visitor_checkin(1, @code, @msg);
--    SELECT @code, @msg;
--
-- =========================================================

