-- =========================================================
-- CUHK(SZ) Visitor Management System - Triggers
-- Version: 1.0
-- Date: 2025-10-30
-- Purpose: Implement automated business logic
-- =========================================================

USE visitor_management;

-- Drop existing triggers (if any)
DROP TRIGGER IF EXISTS trg_reservation_after_insert;
DROP TRIGGER IF EXISTS trg_reservation_after_update;
DROP TRIGGER IF EXISTS trg_reservation_before_insert;
DROP TRIGGER IF EXISTS trg_reservation_before_update;
DROP TRIGGER IF EXISTS trg_check_blacklist;
DROP TRIGGER IF EXISTS trg_check_capacity;
DROP TRIGGER IF EXISTS trg_auto_create_checkin;
DROP TRIGGER IF EXISTS trg_update_reservation_on_checkout;

-- =========================================================
-- Trigger 1: Auto-generate notifications and logs after reservation creation
-- Purpose: When a new reservation is created, automatically notify admins and log the action
-- =========================================================

DELIMITER //

CREATE TRIGGER trg_reservation_after_insert
AFTER INSERT ON Reservations
FOR EACH ROW
BEGIN
    -- 1. Create audit log
    INSERT INTO AuditLogs (reservation_id, operator_id, action, new_status, details)
    VALUES (
        NEW.reservation_id,
        NEW.visitor_id,
        'create',
        NEW.status,
        CONCAT('Reservation created: ', NEW.purpose)
    );
    
    -- 2. Notify visitor that reservation has been submitted
    INSERT INTO Notifications (user_id, reservation_id, message, type)
    VALUES (
        NEW.visitor_id,
        NEW.reservation_id,
        CONCAT('Your reservation has been submitted for date: ', NEW.visit_date, '. Please wait for approval.'),
        'system'
    );
    
    -- 3. Notify all admins about new pending reservation
    INSERT INTO Notifications (user_id, reservation_id, message, type)
    SELECT 
        user_id,
        NEW.reservation_id,
        CONCAT('New reservation pending approval: ', NEW.purpose, ' (', NEW.visit_date, ')'),
        'system'
    FROM Users
    WHERE role IN ('staff', 'admin') AND status = 'active';
    
    -- 4. Auto-create check-in record (pre-filled)
    INSERT INTO CheckIns (reservation_id, status, qr_code)
    VALUES (
        NEW.reservation_id,
        'not_arrived',
        CONCAT('QR', LPAD(NEW.reservation_id, 8, '0'))
    );
END//

DELIMITER ;


-- =========================================================
-- Trigger 2: Auto-notify and log after reservation status update
-- Purpose: When reservation status changes (approved/denied/cancelled), automatically send notifications
-- =========================================================

DELIMITER //

CREATE TRIGGER trg_reservation_after_update
AFTER UPDATE ON Reservations
FOR EACH ROW
BEGIN
    DECLARE notification_message TEXT;
    DECLARE notification_type VARCHAR(20);
    
    -- Check if status has changed
    IF NEW.status != OLD.status THEN
        
        -- 1. Record audit log
        INSERT INTO AuditLogs (
            reservation_id, 
            operator_id, 
            action, 
            old_status, 
            new_status,
            details
        )
        VALUES (
            NEW.reservation_id,
            COALESCE(NEW.reviewer_id, NEW.visitor_id),
            CASE 
                WHEN NEW.status = 'approved' THEN 'approve'
                WHEN NEW.status = 'denied' THEN 'deny'
                WHEN NEW.status = 'cancelled' THEN 'cancel'
                ELSE 'update'
            END,
            OLD.status,
            NEW.status,
            COALESCE(NEW.review_comment, 'Status updated')
        );
        
        -- 2. Generate different notifications based on status
        IF NEW.status = 'approved' THEN
            SET notification_message = CONCAT(
                '🎉 Your reservation has been approved!',
                '\nDate: ', NEW.visit_date,
                '\nTime: ', NEW.visit_time_start, ' - ', NEW.visit_time_end,
                '\nLocation ID: ', NEW.location_id,
                COALESCE(CONCAT('\nReview comment: ', NEW.review_comment), '')
            );
            SET notification_type = 'approval';
            
        ELSEIF NEW.status = 'denied' THEN
            SET notification_message = CONCAT(
                '❌ Your reservation was not approved.',
                '\nDate: ', NEW.visit_date,
                COALESCE(CONCAT('\nReason: ', NEW.review_comment), '\nReason: Not provided')
            );
            SET notification_type = 'denial';
            
        ELSEIF NEW.status = 'cancelled' THEN
            SET notification_message = CONCAT(
                'Your reservation has been cancelled.',
                '\nDate: ', NEW.visit_date
            );
            SET notification_type = 'system';
            
        ELSEIF NEW.status = 'completed' THEN
            SET notification_message = CONCAT(
                '✅ Your visit has been completed. Thank you for visiting!',
                '\nVisit date: ', NEW.visit_date
            );
            SET notification_type = 'system';
        END IF;
        
        -- 3. Send notification to visitor
        IF notification_message IS NOT NULL THEN
            INSERT INTO Notifications (user_id, reservation_id, message, type)
            VALUES (NEW.visitor_id, NEW.reservation_id, notification_message, notification_type);
        END IF;
        
    END IF;
END//

DELIMITER ;


-- =========================================================
-- Trigger 3: Check blacklist before inserting reservation
-- Purpose: Prevent blacklisted users from creating reservations
-- =========================================================

DELIMITER //

CREATE TRIGGER trg_check_blacklist
BEFORE INSERT ON Reservations
FOR EACH ROW
BEGIN
    DECLARE is_blacklisted INT;
    
    -- Check if user is in blacklist
    SELECT COUNT(*) INTO is_blacklisted
    FROM Blacklist
    WHERE user_id = NEW.visitor_id
      AND is_active = TRUE
      AND (ban_until IS NULL OR ban_until > NOW());
    
    -- If blacklisted, reject reservation creation
    IF is_blacklisted > 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Your account has been restricted. Unable to create reservation. Please contact administrator.';
    END IF;
END//

DELIMITER ;


-- =========================================================
-- Trigger 4: Check location capacity limit
-- Purpose: Ensure reservations don't exceed location capacity for the same time slot
-- =========================================================

DELIMITER //

CREATE TRIGGER trg_check_capacity
BEFORE INSERT ON Reservations
FOR EACH ROW
BEGIN
    DECLARE location_capacity INT;
    DECLARE current_approved_count INT;
    
    -- Get location capacity
    SELECT capacity INTO location_capacity
    FROM Locations
    WHERE location_id = NEW.location_id;
    
    -- Count approved reservations in the same time slot
    SELECT COUNT(*) INTO current_approved_count
    FROM Reservations
    WHERE location_id = NEW.location_id
      AND visit_date = NEW.visit_date
      AND status = 'approved'
      AND (
          -- Time slot overlap detection
          (NEW.visit_time_start < visit_time_end AND NEW.visit_time_end > visit_time_start)
      );
    
    -- If exceeds capacity, add warning (don't block, as it still needs approval)
    IF current_approved_count >= location_capacity THEN
        -- Can choose to set as warning or directly reject
        -- Here we allow creation but will remind admin during approval
        SET NEW.purpose = CONCAT('[Capacity Warning] ', NEW.purpose);
    END IF;
END//

DELIMITER ;


-- =========================================================
-- Trigger 5: Validate time rationality before updating reservation
-- Purpose: Ensure modified reservation time is still valid
-- =========================================================

DELIMITER //

CREATE TRIGGER trg_reservation_before_update
BEFORE UPDATE ON Reservations
FOR EACH ROW
BEGIN
    -- Check if end time is later than start time
    IF NEW.visit_time_end <= NEW.visit_time_start THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'End time must be later than start time';
    END IF;
    
    -- Check if visit date is in the past (only when modifying date)
    IF NEW.visit_date < CURDATE() AND NEW.visit_date != OLD.visit_date THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Cannot book a past date';
    END IF;
    
    -- If modified an approved reservation, reset to pending status
    IF OLD.status = 'approved' AND (
        NEW.visit_date != OLD.visit_date OR
        NEW.visit_time_start != OLD.visit_time_start OR
        NEW.visit_time_end != OLD.visit_time_end OR
        NEW.location_id != OLD.location_id
    ) THEN
        SET NEW.status = 'pending';
        SET NEW.reviewer_id = NULL;
        SET NEW.review_time = NULL;
        SET NEW.review_comment = CONCAT('[Re-approval required] Reason: Reservation information modified');
    END IF;
END//

DELIMITER ;


-- =========================================================
-- Trigger 6: Auto-update reservation status to completed on checkout
-- Purpose: When visitor checks out, automatically mark reservation as completed
-- =========================================================

DELIMITER //

CREATE TRIGGER trg_update_reservation_on_checkout
AFTER UPDATE ON CheckIns
FOR EACH ROW
BEGIN
    -- When check-in status changes to checked_out, update reservation status
    IF NEW.status = 'checked_out' AND OLD.status != 'checked_out' THEN
        UPDATE Reservations
        SET status = 'completed'
        WHERE reservation_id = NEW.reservation_id
          AND status = 'approved';
    END IF;
END//

DELIMITER ;


-- =========================================================
-- Trigger 7: Clean up related data before deleting user (optional, use with caution)
-- Purpose: Ensure data consistency
-- =========================================================

DELIMITER //

CREATE TRIGGER trg_user_before_delete
BEFORE DELETE ON Users
FOR EACH ROW
BEGIN
    -- Record delete operation to log table
    -- Note: Due to foreign key cascade delete, related records will be auto-deleted
    -- This just records the delete event
    
    INSERT INTO AuditLogs (
        reservation_id,
        operator_id,
        action,
        details,
        timestamp
    )
    VALUES (
        NULL,
        OLD.user_id,
        'delete',
        CONCAT('User deleted: ', OLD.username, ' (', OLD.email, ')'),
        CURRENT_TIMESTAMP
    );
END//

DELIMITER ;


-- =========================================================
-- Trigger Testing and Validation
-- =========================================================

-- Show all triggers
SHOW TRIGGERS;

-- Show triggers for specific tables
SELECT 
    TRIGGER_NAME,
    EVENT_MANIPULATION,
    EVENT_OBJECT_TABLE,
    ACTION_TIMING,
    ACTION_STATEMENT
FROM INFORMATION_SCHEMA.TRIGGERS
WHERE TRIGGER_SCHEMA = 'visitor_management'
ORDER BY EVENT_OBJECT_TABLE, ACTION_TIMING, EVENT_MANIPULATION;

-- Display success message
SELECT '✅ Triggers created successfully!' AS Status;
SELECT '🔧 7 triggers created to implement automated business logic' AS Info;

-- =========================================================
-- Trigger Summary:
--
-- 1. trg_reservation_after_insert
--    - Auto-generate notifications and logs after reservation creation
--    - Notify visitors and admins
--    - Auto-create check-in record
--
-- 2. trg_reservation_after_update
--    - Send notifications after reservation status update
--    - Record status change logs
--    - Generate different messages based on different statuses
--
-- 3. trg_check_blacklist
--    - Prevent blacklisted users from creating reservations
--    - Provide clear error messages
--
-- 4. trg_check_capacity
--    - Check location capacity limits
--    - Mark potentially over-capacity reservations
--
-- 5. trg_reservation_before_update
--    - Validate time logic rationality
--    - Reset approval status when modifying approved reservations
--
-- 6. trg_update_reservation_on_checkout
--    - Auto-complete reservation on checkout
--
-- 7. trg_user_before_delete
--    - Record log before deleting user
--
-- =========================================================

