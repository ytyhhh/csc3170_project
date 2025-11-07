-- =========================================================
-- CUHK(SZ) 访客管理系统 - 数据完整性约束增强
-- 版本: 2.0
-- 日期: 2025-11-07
-- 用途：为表添加CHECK约束，提升数据质量
-- =========================================================

USE visitor_management;

-- =========================================================
-- 第一部分：Users表约束
-- =========================================================

-- 1.1 添加邮箱格式检查
ALTER TABLE Users 
ADD CONSTRAINT chk_email_format 
CHECK (email REGEXP '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$');

-- 1.2 添加手机号格式检查（支持中国手机号：1开头，11位数字）
ALTER TABLE Users 
ADD CONSTRAINT chk_phone_format 
CHECK (phone REGEXP '^1[3-9][0-9]{9}$' OR LENGTH(phone) >= 8);

-- 1.3 添加用户名长度检查
ALTER TABLE Users 
ADD CONSTRAINT chk_username_length 
CHECK (CHAR_LENGTH(username) >= 3 AND CHAR_LENGTH(username) <= 50);

-- 1.4 确保邮箱不为空字符串
ALTER TABLE Users 
ADD CONSTRAINT chk_email_not_empty 
CHECK (CHAR_LENGTH(TRIM(email)) > 0);


-- =========================================================
-- 第二部分：Locations表约束
-- =========================================================

-- 2.1 容量必须为正数且合理（1-1000人）
ALTER TABLE Locations 
ADD CONSTRAINT chk_capacity_range 
CHECK (capacity > 0 AND capacity <= 1000);

-- 2.2 地点名称不能为空字符串
ALTER TABLE Locations 
ADD CONSTRAINT chk_location_name_valid 
CHECK (CHAR_LENGTH(TRIM(location_name)) >= 2);

-- 2.3 建筑名称不能为空
ALTER TABLE Locations 
ADD CONSTRAINT chk_building_not_empty 
CHECK (CHAR_LENGTH(TRIM(building)) > 0);


-- =========================================================
-- 第三部分：Reservations表约束增强
-- =========================================================

-- 3.1 访客人数必须为正数且不超过50（可根据实际调整）
ALTER TABLE Reservations 
ADD CONSTRAINT chk_visitor_count_range 
CHECK (visitor_count > 0 AND visitor_count <= 50);

-- 3.2 确保预约时长合理（最少30分钟，最多8小时）
ALTER TABLE Reservations 
ADD CONSTRAINT chk_duration_reasonable 
CHECK (
    TIMESTAMPDIFF(MINUTE, visit_time_start, visit_time_end) >= 30 
    AND TIMESTAMPDIFF(HOUR, visit_time_start, visit_time_end) <= 8
);

-- 3.3 访问目的不能为空且有最小长度要求
ALTER TABLE Reservations 
ADD CONSTRAINT chk_purpose_valid 
CHECK (CHAR_LENGTH(TRIM(purpose)) >= 5 AND CHAR_LENGTH(purpose) <= 500);

-- 3.4 预约日期不能是过去的日期（创建时）
-- 注意：这个约束在更新时可能会有问题，可以考虑在触发器中处理
ALTER TABLE Reservations 
ADD CONSTRAINT chk_visit_date_not_past 
CHECK (visit_date >= CURDATE());

-- 3.5 确保时间在合理范围内（8:00-22:00）
ALTER TABLE Reservations 
ADD CONSTRAINT chk_visit_time_range 
CHECK (
    visit_time_start >= '08:00:00' 
    AND visit_time_end <= '22:00:00'
);


-- =========================================================
-- 第四部分：CheckIns表约束
-- =========================================================

-- 4.1 确保签到时间早于签出时间
ALTER TABLE CheckIns 
ADD CONSTRAINT chk_checkout_after_checkin 
CHECK (
    checkout_time IS NULL 
    OR checkin_time IS NULL 
    OR checkout_time > checkin_time
);

-- 4.2 QR码格式检查（如果使用）
ALTER TABLE CheckIns 
ADD CONSTRAINT chk_qr_code_format 
CHECK (qr_code IS NULL OR CHAR_LENGTH(qr_code) >= 6);


-- =========================================================
-- 第五部分：Blacklist表约束
-- =========================================================

-- 5.1 确保封禁原因不为空且有意义
ALTER TABLE Blacklist 
ADD CONSTRAINT chk_blacklist_reason_valid 
CHECK (CHAR_LENGTH(TRIM(reason)) >= 10);

-- 5.2 如果有解禁时间，必须晚于封禁时间
ALTER TABLE Blacklist 
ADD CONSTRAINT chk_ban_until_after_banned 
CHECK (ban_until IS NULL OR ban_until > banned_at);


-- =========================================================
-- 第六部分：Notifications表约束
-- =========================================================

-- 6.1 通知消息不能为空
ALTER TABLE Notifications 
ADD CONSTRAINT chk_notification_message_valid 
CHECK (CHAR_LENGTH(TRIM(message)) >= 5);


-- =========================================================
-- 验证约束是否创建成功
-- =========================================================

-- 查看Users表的约束
SELECT 
    CONSTRAINT_NAME,
    CONSTRAINT_TYPE,
    CHECK_CLAUSE
FROM INFORMATION_SCHEMA.TABLE_CONSTRAINTS tc
LEFT JOIN INFORMATION_SCHEMA.CHECK_CONSTRAINTS cc 
    ON tc.CONSTRAINT_NAME = cc.CONSTRAINT_NAME 
    AND tc.CONSTRAINT_SCHEMA = cc.CONSTRAINT_SCHEMA
WHERE tc.TABLE_SCHEMA = 'visitor_management'
  AND tc.TABLE_NAME = 'Users'
  AND tc.CONSTRAINT_TYPE = 'CHECK';

-- 查看Reservations表的约束
SELECT 
    CONSTRAINT_NAME,
    CONSTRAINT_TYPE,
    CHECK_CLAUSE
FROM INFORMATION_SCHEMA.TABLE_CONSTRAINTS tc
LEFT JOIN INFORMATION_SCHEMA.CHECK_CONSTRAINTS cc 
    ON tc.CONSTRAINT_NAME = cc.CONSTRAINT_NAME 
    AND tc.CONSTRAINT_SCHEMA = cc.CONSTRAINT_SCHEMA
WHERE tc.TABLE_SCHEMA = 'visitor_management'
  AND tc.TABLE_NAME = 'Reservations'
  AND tc.CONSTRAINT_TYPE = 'CHECK';

-- 显示成功信息
SELECT '✅ 数据完整性约束添加成功！' AS Status;
SELECT '🛡️ 共添加15+个CHECK约束，保证数据质量' AS Info;

-- =========================================================
-- 测试约束（可选）
-- =========================================================

-- 测试1：尝试插入无效邮箱（应该失败）
-- INSERT INTO Users (username, password_hash, email, phone, role) 
-- VALUES ('test_user', 'hash', 'invalid-email', '13800138000', 'visitor');

-- 测试2：尝试插入超长预约时长（应该失败）
-- INSERT INTO Reservations (visitor_id, visit_date, visit_time_start, visit_time_end, location_id, purpose) 
-- VALUES (1, '2025-12-01', '08:00:00', '20:00:00', 1, '测试超长预约');

-- 测试3：尝试插入负数容量（应该失败）
-- INSERT INTO Locations (location_name, building, capacity) 
-- VALUES ('测试地点', '测试楼', -10);

-- =========================================================
-- 注意事项：
-- 1. 如果表中已有不符合约束的数据，添加约束会失败
-- 2. 需要先清理或修正不符合约束的数据
-- 3. 某些约束可能需要根据业务需求调整参数
-- 4. 建议在测试环境先验证，然后再应用到生产环境
-- =========================================================

