-- =========================================================
-- CUHK(SZ) 访客管理系统 - 触发器脚本
-- 版本: 1.0
-- 日期: 2025-10-30
-- 用途：实现自动化业务逻辑
-- =========================================================

USE visitor_management;

-- 删除已存在的触发器（如果有）
DROP TRIGGER IF EXISTS trg_reservation_after_insert;
DROP TRIGGER IF EXISTS trg_reservation_after_update;
DROP TRIGGER IF EXISTS trg_reservation_before_insert;
DROP TRIGGER IF EXISTS trg_reservation_before_update;
DROP TRIGGER IF EXISTS trg_check_blacklist;
DROP TRIGGER IF EXISTS trg_check_capacity;
DROP TRIGGER IF EXISTS trg_auto_create_checkin;
DROP TRIGGER IF EXISTS trg_update_reservation_on_checkout;

-- =========================================================
-- 触发器1：预约创建后自动生成通知和日志
-- 用途：当创建新预约时，自动通知管理员并记录日志
-- =========================================================

DELIMITER //

CREATE TRIGGER trg_reservation_after_insert
AFTER INSERT ON Reservations
FOR EACH ROW
BEGIN
    -- 1. 创建审计日志
    INSERT INTO AuditLogs (reservation_id, operator_id, action, new_status, details)
    VALUES (
        NEW.reservation_id,
        NEW.visitor_id,
        'create',
        NEW.status,
        CONCAT('创建预约：', NEW.purpose)
    );
    
    -- 2. 通知访客预约已提交
    INSERT INTO Notifications (user_id, reservation_id, message, type)
    VALUES (
        NEW.visitor_id,
        NEW.reservation_id,
        CONCAT('您的预约已提交，预约日期：', NEW.visit_date, '，请等待审批。'),
        'system'
    );
    
    -- 3. 通知所有管理员有新的待审批预约
    INSERT INTO Notifications (user_id, reservation_id, message, type)
    SELECT 
        user_id,
        NEW.reservation_id,
        CONCAT('新的预约待审批：', NEW.purpose, '（', NEW.visit_date, '）'),
        'system'
    FROM Users
    WHERE role IN ('staff', 'admin') AND status = 'active';
    
    -- 4. 自动创建签到记录（预填充）
    INSERT INTO CheckIns (reservation_id, status, qr_code)
    VALUES (
        NEW.reservation_id,
        'not_arrived',
        CONCAT('QR', LPAD(NEW.reservation_id, 8, '0'))
    );
END//

DELIMITER ;


-- =========================================================
-- 触发器2：预约状态更新后自动通知和记录
-- 用途：当预约状态变更时（审批/拒绝/取消），自动发送通知
-- =========================================================

DELIMITER //

CREATE TRIGGER trg_reservation_after_update
AFTER UPDATE ON Reservations
FOR EACH ROW
BEGIN
    DECLARE notification_message TEXT;
    DECLARE notification_type VARCHAR(20);
    
    -- 检查状态是否发生变化
    IF NEW.status != OLD.status THEN
        
        -- 1. 记录审计日志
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
            COALESCE(NEW.review_comment, '状态更新')
        );
        
        -- 2. 根据不同状态生成不同通知
        IF NEW.status = 'approved' THEN
            SET notification_message = CONCAT(
                '🎉 您的预约已通过审批！',
                '\n预约日期：', NEW.visit_date,
                '\n时间：', NEW.visit_time_start, ' - ', NEW.visit_time_end,
                '\n地点ID：', NEW.location_id,
                COALESCE(CONCAT('\n审批备注：', NEW.review_comment), '')
            );
            SET notification_type = 'approval';
            
        ELSEIF NEW.status = 'denied' THEN
            SET notification_message = CONCAT(
                '❌ 您的预约未通过审批。',
                '\n预约日期：', NEW.visit_date,
                COALESCE(CONCAT('\n原因：', NEW.review_comment), '\n原因：未提供')
            );
            SET notification_type = 'denial';
            
        ELSEIF NEW.status = 'cancelled' THEN
            SET notification_message = CONCAT(
                '您的预约已取消。',
                '\n预约日期：', NEW.visit_date
            );
            SET notification_type = 'system';
            
        ELSEIF NEW.status = 'completed' THEN
            SET notification_message = CONCAT(
                '✅ 您的访问已完成，感谢您的到访！',
                '\n访问日期：', NEW.visit_date
            );
            SET notification_type = 'system';
        END IF;
        
        -- 3. 发送通知给访客
        IF notification_message IS NOT NULL THEN
            INSERT INTO Notifications (user_id, reservation_id, message, type)
            VALUES (NEW.visitor_id, NEW.reservation_id, notification_message, notification_type);
        END IF;
        
    END IF;
END//

DELIMITER ;


-- =========================================================
-- 触发器3：插入预约前检查黑名单
-- 用途：阻止黑名单用户创建预约
-- =========================================================

DELIMITER //

CREATE TRIGGER trg_check_blacklist
BEFORE INSERT ON Reservations
FOR EACH ROW
BEGIN
    DECLARE is_blacklisted INT;
    
    -- 检查用户是否在黑名单中
    SELECT COUNT(*) INTO is_blacklisted
    FROM Blacklist
    WHERE user_id = NEW.visitor_id
      AND is_active = TRUE
      AND (ban_until IS NULL OR ban_until > NOW());
    
    -- 如果在黑名单中，拒绝创建预约
    IF is_blacklisted > 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = '您的账户已被限制访问，无法创建预约。请联系管理员。';
    END IF;
END//

DELIMITER ;


-- =========================================================
-- 触发器4：检查地点容量限制
-- 用途：确保同一时段同一地点的预约不超过容量
-- =========================================================

DELIMITER //

CREATE TRIGGER trg_check_capacity
BEFORE INSERT ON Reservations
FOR EACH ROW
BEGIN
    DECLARE location_capacity INT;
    DECLARE current_approved_count INT;
    
    -- 获取地点容量
    SELECT capacity INTO location_capacity
    FROM Locations
    WHERE location_id = NEW.location_id;
    
    -- 计算该时段已批准的预约数量
    SELECT COUNT(*) INTO current_approved_count
    FROM Reservations
    WHERE location_id = NEW.location_id
      AND visit_date = NEW.visit_date
      AND status = 'approved'
      AND (
          -- 时间段重叠检测
          (NEW.visit_time_start < visit_time_end AND NEW.visit_time_end > visit_time_start)
      );
    
    -- 如果超过容量，给出提示（不阻止，因为还需要审批）
    IF current_approved_count >= location_capacity THEN
        -- 可以选择设置为warning或者直接拒绝
        -- 这里我们允许创建但会在审批时提醒管理员
        SET NEW.purpose = CONCAT('[容量警告] ', NEW.purpose);
    END IF;
END//

DELIMITER ;


-- =========================================================
-- 触发器5：更新预约前验证时间合理性
-- 用途：确保修改后的预约时间仍然合理
-- =========================================================

DELIMITER //

CREATE TRIGGER trg_reservation_before_update
BEFORE UPDATE ON Reservations
FOR EACH ROW
BEGIN
    -- 检查结束时间是否晚于开始时间
    IF NEW.visit_time_end <= NEW.visit_time_start THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = '结束时间必须晚于开始时间';
    END IF;
    
    -- 检查访问日期是否为过去日期（只在修改日期时检查）
    IF NEW.visit_date < CURDATE() AND NEW.visit_date != OLD.visit_date THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = '不能预约过去的日期';
    END IF;
    
    -- 如果修改了已审批的预约，重置为待审批状态
    IF OLD.status = 'approved' AND (
        NEW.visit_date != OLD.visit_date OR
        NEW.visit_time_start != OLD.visit_time_start OR
        NEW.visit_time_end != OLD.visit_time_end OR
        NEW.location_id != OLD.location_id
    ) THEN
        SET NEW.status = 'pending';
        SET NEW.reviewer_id = NULL;
        SET NEW.review_time = NULL;
        SET NEW.review_comment = CONCAT('[需重新审批] 原因：预约信息已修改');
    END IF;
END//

DELIMITER ;


-- =========================================================
-- 触发器6：签出时自动更新预约状态为completed
-- 用途：当访客签出时，自动将预约标记为完成
-- =========================================================

DELIMITER //

CREATE TRIGGER trg_update_reservation_on_checkout
AFTER UPDATE ON CheckIns
FOR EACH ROW
BEGIN
    -- 当签到状态变为checked_out时，更新预约状态
    IF NEW.status = 'checked_out' AND OLD.status != 'checked_out' THEN
        UPDATE Reservations
        SET status = 'completed'
        WHERE reservation_id = NEW.reservation_id
          AND status = 'approved';
    END IF;
END//

DELIMITER ;


-- =========================================================
-- 触发器7：删除用户前清理相关数据（可选，谨慎使用）
-- 用途：确保数据一致性
-- =========================================================

DELIMITER //

CREATE TRIGGER trg_user_before_delete
BEFORE DELETE ON Users
FOR EACH ROW
BEGIN
    -- 记录删除操作到日志表
    -- 注意：由于外键级联删除，相关记录会自动删除
    -- 这里只是记录一下删除事件
    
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
        CONCAT('用户被删除：', OLD.username, ' (', OLD.email, ')'),
        CURRENT_TIMESTAMP
    );
END//

DELIMITER ;


-- =========================================================
-- 触发器测试和验证
-- =========================================================

-- 查看所有触发器
SHOW TRIGGERS;

-- 查看特定表的触发器
SELECT 
    TRIGGER_NAME,
    EVENT_MANIPULATION,
    EVENT_OBJECT_TABLE,
    ACTION_TIMING,
    ACTION_STATEMENT
FROM INFORMATION_SCHEMA.TRIGGERS
WHERE TRIGGER_SCHEMA = 'visitor_management'
ORDER BY EVENT_OBJECT_TABLE, ACTION_TIMING, EVENT_MANIPULATION;

-- 显示成功信息
SELECT '✅ 触发器创建成功！' AS Status;
SELECT '🔧 共创建7个触发器，实现自动化业务逻辑' AS Info;

-- =========================================================
-- 触发器说明总结：
--
-- 1. trg_reservation_after_insert
--    - 预约创建后自动生成通知和日志
--    - 通知访客和管理员
--    - 自动创建签到记录
--
-- 2. trg_reservation_after_update
--    - 预约状态更新后发送通知
--    - 记录状态变更日志
--    - 根据不同状态生成不同消息
--
-- 3. trg_check_blacklist
--    - 阻止黑名单用户创建预约
--    - 提供清晰的错误提示
--
-- 4. trg_check_capacity
--    - 检查地点容量限制
--    - 标记可能超容量的预约
--
-- 5. trg_reservation_before_update
--    - 验证时间逻辑合理性
--    - 修改已审批预约时重置审批状态
--
-- 6. trg_update_reservation_on_checkout
--    - 签出时自动完成预约
--
-- 7. trg_user_before_delete
--    - 删除用户前记录日志
--
-- =========================================================

