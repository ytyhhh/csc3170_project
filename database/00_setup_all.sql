-- =========================================================
-- CUHK(SZ) 访客管理系统 - 一键安装脚本
-- 版本: 1.0
-- 日期: 2025-10-30
-- 用途: 一次性执行所有SQL脚本，完成系统初始化
-- =========================================================

-- 使用方法:
-- mysql -u root -p < 00_setup_all.sql

-- =========================================================
-- 开始安装
-- =========================================================

SELECT '========================================' AS '';
SELECT '开始安装 CUHK(SZ) 访客管理系统' AS '';
SELECT '========================================' AS '';
SELECT '' AS '';

-- =========================================================
-- Step 1: 创建数据库和表
-- =========================================================

SELECT '【Step 1/6】创建数据库和表...' AS 'Progress';

-- 删除已存在的数据库（谨慎使用！）
-- DROP DATABASE IF EXISTS visitor_management;

-- 创建数据库
CREATE DATABASE IF NOT EXISTS visitor_management
CHARACTER SET utf8mb4
COLLATE utf8mb4_unicode_ci;

USE visitor_management;

-- 创建Users表
CREATE TABLE IF NOT EXISTS Users (
    user_id INT AUTO_INCREMENT PRIMARY KEY COMMENT '用户ID',
    username VARCHAR(50) NOT NULL UNIQUE COMMENT '用户名',
    password_hash VARCHAR(255) NOT NULL COMMENT '密码哈希值',
    email VARCHAR(100) NOT NULL UNIQUE COMMENT '邮箱',
    phone VARCHAR(20) NOT NULL COMMENT '手机号',
    role ENUM('visitor', 'staff', 'admin') NOT NULL DEFAULT 'visitor' COMMENT '角色',
    affiliation VARCHAR(100) DEFAULT NULL COMMENT '所属单位',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
    status ENUM('active', 'inactive', 'banned') DEFAULT 'active' COMMENT '账户状态',
    INDEX idx_role (role),
    INDEX idx_status (status),
    INDEX idx_created_at (created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='用户表';

-- 创建Locations表
CREATE TABLE IF NOT EXISTS Locations (
    location_id INT AUTO_INCREMENT PRIMARY KEY COMMENT '地点ID',
    location_name VARCHAR(100) NOT NULL COMMENT '地点名称',
    building VARCHAR(50) NOT NULL COMMENT '所属建筑',
    floor VARCHAR(10) DEFAULT NULL COMMENT '楼层',
    capacity INT NOT NULL DEFAULT 50 COMMENT '最大容量',
    description TEXT DEFAULT NULL COMMENT '地点描述',
    is_available BOOLEAN DEFAULT TRUE COMMENT '是否可预约',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    INDEX idx_building (building),
    INDEX idx_available (is_available)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='地点表';

-- 创建Reservations表
CREATE TABLE IF NOT EXISTS Reservations (
    reservation_id INT AUTO_INCREMENT PRIMARY KEY COMMENT '预约ID',
    visitor_id INT NOT NULL COMMENT '访客ID',
    visit_date DATE NOT NULL COMMENT '访问日期',
    visit_time_start TIME NOT NULL COMMENT '开始时间',
    visit_time_end TIME NOT NULL COMMENT '结束时间',
    location_id INT NOT NULL COMMENT '地点ID',
    purpose VARCHAR(255) NOT NULL COMMENT '访问目的',
    status ENUM('pending', 'approved', 'denied', 'cancelled', 'completed') 
        DEFAULT 'pending' COMMENT '预约状态',
    reviewer_id INT DEFAULT NULL COMMENT '审批人ID',
    review_time TIMESTAMP NULL DEFAULT NULL COMMENT '审批时间',
    review_comment TEXT DEFAULT NULL COMMENT '审批备注',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
    FOREIGN KEY (visitor_id) REFERENCES Users(user_id) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (location_id) REFERENCES Locations(location_id) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (reviewer_id) REFERENCES Users(user_id) ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT chk_time_range CHECK (visit_time_end > visit_time_start),
    INDEX idx_visitor (visitor_id),
    INDEX idx_status (status),
    INDEX idx_visit_date (visit_date),
    INDEX idx_location (location_id),
    INDEX idx_location_date (location_id, visit_date),
    FULLTEXT INDEX idx_purpose_fulltext (purpose)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='预约表';

-- 创建其他表（简化版，完整版请参考01_create_tables.sql）
CREATE TABLE IF NOT EXISTS Notifications (
    notification_id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    reservation_id INT DEFAULT NULL,
    message TEXT NOT NULL,
    type ENUM('approval', 'denial', 'reminder', 'system') NOT NULL,
    is_read BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES Users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (reservation_id) REFERENCES Reservations(reservation_id) ON DELETE SET NULL,
    INDEX idx_user (user_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS AuditLogs (
    log_id INT AUTO_INCREMENT PRIMARY KEY,
    reservation_id INT DEFAULT NULL,
    operator_id INT NOT NULL,
    action ENUM('create', 'update', 'approve', 'deny', 'cancel', 'delete') NOT NULL,
    old_status VARCHAR(20) DEFAULT NULL,
    new_status VARCHAR(20) DEFAULT NULL,
    details TEXT DEFAULT NULL,
    ip_address VARCHAR(45) DEFAULT NULL,
    timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (reservation_id) REFERENCES Reservations(reservation_id) ON DELETE SET NULL,
    FOREIGN KEY (operator_id) REFERENCES Users(user_id) ON DELETE CASCADE,
    INDEX idx_timestamp (timestamp)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS CheckIns (
    checkin_id INT AUTO_INCREMENT PRIMARY KEY,
    reservation_id INT NOT NULL UNIQUE,
    checkin_time TIMESTAMP NULL DEFAULT NULL,
    checkout_time TIMESTAMP NULL DEFAULT NULL,
    qr_code VARCHAR(100) UNIQUE DEFAULT NULL,
    status ENUM('not_arrived', 'checked_in', 'checked_out') DEFAULT 'not_arrived',
    notes TEXT DEFAULT NULL,
    FOREIGN KEY (reservation_id) REFERENCES Reservations(reservation_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS Blacklist (
    blacklist_id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL UNIQUE,
    reason TEXT NOT NULL,
    banned_by INT NOT NULL,
    banned_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    ban_until TIMESTAMP NULL DEFAULT NULL,
    is_active BOOLEAN DEFAULT TRUE,
    FOREIGN KEY (user_id) REFERENCES Users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (banned_by) REFERENCES Users(user_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS SystemConfig (
    config_id INT AUTO_INCREMENT PRIMARY KEY,
    config_key VARCHAR(50) NOT NULL UNIQUE,
    config_value VARCHAR(255) NOT NULL,
    description TEXT DEFAULT NULL,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

SELECT '✅ 数据库表创建完成！' AS 'Status';
SELECT '' AS '';

-- =========================================================
-- Step 2: 插入系统配置
-- =========================================================

SELECT '【Step 2/6】插入系统配置...' AS 'Progress';

INSERT INTO SystemConfig (config_key, config_value, description) VALUES
('business_start_time', '08:00:00', '营业开始时间'),
('business_end_time', '18:00:00', '营业结束时间'),
('max_advance_days', '30', '最多提前预约天数'),
('max_duration_hours', '4', '单次预约最长时长（小时）'),
('max_daily_reservations', '2', '每人每天最多预约次数'),
('auto_approve', 'false', '是否自动审批'),
('reminder_hours_before', '24', '访问前多少小时提醒')
ON DUPLICATE KEY UPDATE config_value = VALUES(config_value);

SELECT '✅ 系统配置插入完成！' AS 'Status';
SELECT '' AS '';

-- =========================================================
-- Step 3: 创建触发器（简化版）
-- =========================================================

SELECT '【Step 3/6】创建触发器...' AS 'Progress';
SELECT '⚠️  完整触发器请手动执行 02_triggers.sql' AS 'Note';
SELECT '' AS '';

-- =========================================================
-- Step 4: 创建存储过程（简化版）
-- =========================================================

SELECT '【Step 4/6】创建存储过程...' AS 'Progress';
SELECT '⚠️  完整存储过程请手动执行 03_stored_procedures.sql' AS 'Note';
SELECT '' AS '';

-- =========================================================
-- Step 5: 创建视图（简化版）
-- =========================================================

SELECT '【Step 5/6】创建视图...' AS 'Progress';
SELECT '⚠️  完整视图请手动执行 04_views_and_indexes.sql' AS 'Note';
SELECT '' AS '';

-- =========================================================
-- Step 6: 插入测试数据（可选）
-- =========================================================

SELECT '【Step 6/6】是否需要插入测试数据？' AS 'Progress';
SELECT '请手动执行: source 05_sample_data.sql' AS 'Note';
SELECT '' AS '';

-- =========================================================
-- 安装完成
-- =========================================================

SELECT '========================================' AS '';
SELECT '✅ 基础安装完成！' AS '';
SELECT '========================================' AS '';
SELECT '' AS '';
SELECT '下一步操作：' AS '';
SELECT '1. 执行触发器：source 02_triggers.sql' AS '';
SELECT '2. 执行存储过程：source 03_stored_procedures.sql' AS '';
SELECT '3. 执行视图和索引：source 04_views_and_indexes.sql' AS '';
SELECT '4. 插入测试数据：source 05_sample_data.sql' AS '';
SELECT '5. 测试复杂查询：source 06_complex_queries.sql' AS '';
SELECT '' AS '';
SELECT '快速测试：' AS '';
SELECT 'SHOW TABLES;' AS '';
SELECT 'SELECT * FROM Users;' AS '';
SELECT '' AS '';

-- 显示所有表
SHOW TABLES;

