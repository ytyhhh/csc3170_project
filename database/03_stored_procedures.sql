-- =========================================================
-- CUHK(SZ) Visitor Management System - Stored Procedures
-- Version: 1.0
-- Date: 2025-10-30
-- Purpose: Encapsulate complex business logic, improve performance and maintainability
-- =========================================================

USE visitor_management;

-- Drop existing stored procedures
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
-- Stored Procedure 1: Batch Approve Reservations
-- Purpose: Admin batch approve multiple reservations
-- Parameters:
--   - p_admin_id: Admin ID
--   - p_reservation_ids: Reservation ID list (comma-separated, e.g. '1,2,3')
--   - p_comment: Approval comment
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
    
    -- Start transaction
    START TRANSACTION;
    
    OPEN v_cursor;
    
    batch_loop: LOOP
        FETCH v_cursor INTO v_reservation_id;
        
        IF v_finished = 1 THEN
            LEAVE batch_loop;
        END IF;
        
        -- Update reservation status
        UPDATE Reservations
        SET status = 'approved',
            reviewer_id = p_admin_id,
            review_time = NOW(),
            review_comment = COALESCE(p_comment, 'Batch approval approved')
        WHERE reservation_id = v_reservation_id;
        
    END LOOP;
    
    CLOSE v_cursor;
    
    -- Commit transaction
    COMMIT;
    
    SELECT CONCAT('✅ Successfully approved ', ROW_COUNT(), ' reservations') AS Result;
END//

DELIMITER ;


-- =========================================================
-- Stored Procedure 2: Batch Deny Reservations
-- Purpose: Admin batch deny multiple reservations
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
        FETCH v_reservation_id INTO v_reservation_id;
        
        IF v_finished = 1 THEN
            LEAVE batch_loop;
        END IF;
        
        UPDATE Reservations
        SET status = 'denied',
            reviewer_id = p_admin_id,
            review_time = NOW(),
            review_comment = COALESCE(p_reason, 'Batch denial')
        WHERE reservation_id = v_reservation_id;
        
    END LOOP;
    
    CLOSE v_cursor;
    COMMIT;
    
    SELECT CONCAT('❌ Successfully denied ', ROW_COUNT(), ' reservations') AS Result;
END//

DELIMITER ;


-- =========================================================
-- Stored Procedure 3: Generate Visitor Statistics Report
-- Purpose: Generate visitor statistics for specified date range
-- Parameters:
--   - p_start_date: Start date
--   - p_end_date: End date
-- =========================================================

DELIMITER //

CREATE PROCEDURE sp_generate_visitor_report(
    IN p_start_date DATE,
    IN p_end_date DATE
)
BEGIN
    SELECT 
        -- Basic statistics
        COUNT(r.reservation_id) AS total_reservations,
        COUNT(DISTINCT r.visitor_id) AS unique_visitors,
        
        -- Group by status
        SUM(CASE WHEN r.status = 'pending' THEN 1 ELSE 0 END) AS pending_count,
        SUM(CASE WHEN r.status = 'approved' THEN 1 ELSE 0 END) AS approved_count,
        SUM(CASE WHEN r.status = 'denied' THEN 1 ELSE 0 END) AS denied_count,
        SUM(CASE WHEN r.status = 'completed' THEN 1 ELSE 0 END) AS completed_count,
        SUM(CASE WHEN r.status = 'cancelled' THEN 1 ELSE 0 END) AS cancelled_count,
        
        -- Approval rate
        ROUND(
            SUM(CASE WHEN r.status = 'approved' THEN 1 ELSE 0 END) * 100.0 / 
            NULLIF(COUNT(r.reservation_id), 0), 
            2
        ) AS approval_rate_percent,
        
        -- Completion rate
        ROUND(
            SUM(CASE WHEN r.status = 'completed' THEN 1 ELSE 0 END) * 100.0 / 
            NULLIF(SUM(CASE WHEN r.status = 'approved' THEN 1 ELSE 0 END), 0), 
            2
        ) AS completion_rate_percent,
        
        -- Average review time (hours)
        ROUND(
            AVG(TIMESTAMPDIFF(HOUR, r.created_at, r.review_time)), 
            2
        ) AS avg_review_hours
        
    FROM Reservations r
    WHERE r.visit_date BETWEEN p_start_date AND p_end_date;
    
    -- Statistics by date
    SELECT 
        r.visit_date,
        COUNT(r.reservation_id) AS daily_total,
        SUM(CASE WHEN r.status = 'approved' THEN 1 ELSE 0 END) AS daily_approved,
        SUM(CASE WHEN r.status = 'completed' THEN 1 ELSE 0 END) AS daily_completed
    FROM Reservations r
    WHERE r.visit_date BETWEEN p_start_date AND p_end_date
    GROUP BY r.visit_date
    ORDER BY r.visit_date;
    
    -- Statistics by visitor type
    SELECT 
        COALESCE(u.affiliation, 'Unclassified') AS visitor_type,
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
-- Stored Procedure 4: Generate Location Usage Report
-- Purpose: Analyze usage and popularity of each location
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
        
        -- Reservation statistics
        COUNT(r.reservation_id) AS total_reservations,
        SUM(CASE WHEN r.status = 'approved' THEN 1 ELSE 0 END) AS approved_count,
        SUM(CASE WHEN r.status = 'completed' THEN 1 ELSE 0 END) AS completed_count,
        
        -- Utilization rate
        ROUND(
            SUM(CASE WHEN r.status = 'completed' THEN 1 ELSE 0 END) * 100.0 / 
            NULLIF(COUNT(r.reservation_id), 0), 
            2
        ) AS utilization_rate_percent,
        
        -- Average daily reservations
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
-- Stored Procedure 5: Check Time Conflict
-- Purpose: Check if specified reservation has time conflicts with other reservations
-- Returns: Number of conflicting reservations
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
          -- Time slot overlap detection
          (p_start_time < visit_time_end AND p_end_time > visit_time_start)
      );
END//

DELIMITER ;


-- =========================================================
-- Stored Procedure 6: Auto Cancel Overdue Reservations
-- Purpose: Scheduled task to cancel reservations that are past visit time but not checked in
-- =========================================================

DELIMITER //

CREATE PROCEDURE sp_cancel_overdue_reservations()
BEGIN
    DECLARE v_cancelled_count INT;
    
    START TRANSACTION;
    
    -- Cancel overdue reservations (visit date passed and not checked in)
    UPDATE Reservations r
    LEFT JOIN CheckIns c ON r.reservation_id = c.reservation_id
    SET r.status = 'cancelled',
        r.review_comment = 'System auto-cancelled: Overdue without check-in'
    WHERE r.status = 'approved'
      AND r.visit_date < CURDATE()
      AND (c.status IS NULL OR c.status = 'not_arrived');
    
    SET v_cancelled_count = ROW_COUNT();
    
    -- Send notifications to affected users
    INSERT INTO Notifications (user_id, reservation_id, message, type)
    SELECT 
        r.visitor_id,
        r.reservation_id,
        CONCAT('Your reservation has been auto-cancelled by the system (overdue without check-in). Visit date: ', r.visit_date),
        'system'
    FROM Reservations r
    WHERE r.status = 'cancelled'
      AND r.review_comment = 'System auto-cancelled: Overdue without check-in';
    
    COMMIT;
    
    SELECT CONCAT('✅ Auto-cancelled ', v_cancelled_count, ' overdue reservations') AS Result;
END//

DELIMITER ;


-- =========================================================
-- Stored Procedure 7: Send Visit Reminder Notifications
-- Purpose: Remind visitors 24 hours in advance of their upcoming visit
-- =========================================================

DELIMITER //

CREATE PROCEDURE sp_send_reminder_notifications()
BEGIN
    DECLARE v_reminder_count INT;
    
    -- Get approved reservations for tomorrow
    INSERT INTO Notifications (user_id, reservation_id, message, type)
    SELECT 
        r.visitor_id,
        r.reservation_id,
        CONCAT(
            '🔔 Visit Reminder: You have a reservation tomorrow ', r.visit_date, ' ',
            r.visit_time_start, ' - ', r.visit_time_end, '.',
            '\nLocation ID: ', r.location_id,
            '\nPlease arrive on time!'
        ),
        'reminder'
    FROM Reservations r
    WHERE r.status = 'approved'
      AND r.visit_date = DATE_ADD(CURDATE(), INTERVAL 1 DAY)
      AND NOT EXISTS (
          -- Avoid duplicate sending
          SELECT 1 FROM Notifications n
          WHERE n.reservation_id = r.reservation_id
            AND n.type = 'reminder'
            AND DATE(n.created_at) = CURDATE()
      );
    
    SET v_reminder_count = ROW_COUNT();
    
    SELECT CONCAT('📧 Sent ', v_reminder_count, ' reminder notifications') AS Result;
END//

DELIMITER ;


-- =========================================================
-- Stored Procedure 8: Get User Reservation History
-- Purpose: Query all reservation records for a user (with detailed information)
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
    
    -- Return total count
    SELECT COUNT(*) AS total_count
    FROM Reservations
    WHERE visitor_id = p_user_id;
END//

DELIMITER ;


-- =========================================================
-- Stored Procedure 9: Get Pending Approval List
-- Purpose: Admin view all pending reservations (sorted by urgency)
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
        
        -- Urgency level (closer to visit date = more urgent)
        CASE 
            WHEN DATEDIFF(r.visit_date, CURDATE()) <= 1 THEN 'Urgent'
            WHEN DATEDIFF(r.visit_date, CURDATE()) <= 3 THEN 'Moderate'
            ELSE 'Normal'
        END AS urgency_level
        
    FROM Reservations r
    JOIN Users u ON r.visitor_id = u.user_id
    JOIN Locations l ON r.location_id = l.location_id
    WHERE r.status = 'pending'
    ORDER BY 
        DATEDIFF(r.visit_date, CURDATE()) ASC,  -- Sort by visit date
        r.created_at ASC  -- For same day, sort by submission time
    LIMIT p_limit OFFSET p_offset;
    
    -- Return total count
    SELECT COUNT(*) AS total_pending
    FROM Reservations
    WHERE status = 'pending';
END//

DELIMITER ;


-- =========================================================
-- Stored Procedure 10: Visitor Check-in
-- Purpose: Handle visitor check-in logic with validation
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
    
    -- Initialize return values
    SET p_result_code = 0;
    SET p_result_message = 'Success';
    
    START TRANSACTION;
    
    -- Check if reservation exists and get information
    SELECT r.status, r.visit_date, c.status
    INTO v_reservation_status, v_visit_date, v_checkin_status
    FROM Reservations r
    LEFT JOIN CheckIns c ON r.reservation_id = c.reservation_id
    WHERE r.reservation_id = p_reservation_id;
    
    -- Validation 1: Is reservation approved
    IF v_reservation_status != 'approved' THEN
        SET p_result_code = 1;
        SET p_result_message = 'Reservation not approved, cannot check in';
        ROLLBACK;
        
    -- Validation 2: Is it the reservation day
    ELSEIF v_visit_date != CURDATE() THEN
        SET p_result_code = 2;
        SET p_result_message = 'Can only check in on the reservation day';
        ROLLBACK;
        
    -- Validation 3: Already checked in
    ELSEIF v_checkin_status = 'checked_in' OR v_checkin_status = 'checked_out' THEN
        SET p_result_code = 3;
        SET p_result_message = 'Already checked in';
        ROLLBACK;
        
    ELSE
        -- Perform check-in
        UPDATE CheckIns
        SET status = 'checked_in',
            checkin_time = NOW()
        WHERE reservation_id = p_reservation_id;
        
        COMMIT;
        SET p_result_message = '✅ Check-in successful';
    END IF;
    
END//

DELIMITER ;


-- =========================================================
-- Stored Procedure 11: Visitor Check-out
-- Purpose: Handle visitor check-out logic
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
        SET p_result_message = 'Please check in first';
        ROLLBACK;
    ELSE
        UPDATE CheckIns
        SET status = 'checked_out',
            checkout_time = NOW()
        WHERE reservation_id = p_reservation_id;
        
        COMMIT;
        SET p_result_message = '✅ Check-out successful. Thank you for visiting!';
    END IF;
    
END//

DELIMITER ;


-- =========================================================
-- View All Stored Procedures
-- =========================================================

SHOW PROCEDURE STATUS WHERE Db = 'visitor_management';

SELECT '✅ Stored procedures created successfully!' AS Status;
SELECT '📦 11 stored procedures created to encapsulate core business logic' AS Info;

-- =========================================================
-- Stored Procedure Usage Examples:
--
-- 1. Batch approval:
--    CALL sp_batch_approve_reservations(1, '1,2,3', 'Batch approved');
--
-- 2. Generate report:
--    CALL sp_generate_visitor_report('2025-01-01', '2025-12-31');
--
-- 3. Check conflict:
--    CALL sp_check_time_conflict(1, '2025-11-01', '10:00', '12:00', NULL, @count);
--    SELECT @count;
--
-- 4. Visitor check-in:
--    CALL sp_visitor_checkin(1, @code, @msg);
--    SELECT @code, @msg;
--
-- =========================================================

