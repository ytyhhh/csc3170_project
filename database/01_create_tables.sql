-- =========================================================
-- CUHK(SZ) 访客管理系统 - 数据库建表脚本
-- 版本: 1.0
-- 日期: 2025-10-30
-- 数据库: MySQL 8.0+
-- =========================================================

-- 删除已存在的数据库（谨慎使用）
-- DROP DATABASE IF EXISTS visitor_management;

-- 创建数据库
CREATE DATABASE IF NOT EXISTS visitor_management
CHARACTER SET utf8mb4
COLLATE utf8mb4_unicode_ci;

USE visitor_management;

-- =========================================================
-- 1. Users Table（用户表）
-- 用途：存储所有系统用户（访客、工作人员、管理员）
-- =========================================================

CREATE TABLE Users (
    user_id INT AUTO_INCREMENT PRIMARY KEY COMMENT '用户ID',
    username VARCHAR(50) NOT NULL UNIQUE COMMENT '用户名',
    password_hash VARCHAR(255) NOT NULL COMMENT '密码哈希值',
    email VARCHAR(100) NOT NULL UNIQUE COMMENT '邮箱',
    phone VARCHAR(20) NOT NULL COMMENT '手机号',
    role ENUM('visitor', 'staff', 'admin') NOT NULL DEFAULT 'visitor' COMMENT '角色：访客/工作人员/管理员',
    affiliation VARCHAR(100) DEFAULT NULL COMMENT '所属单位（家长/校友/企业等）',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
    status ENUM('active', 'inactive', 'banned') DEFAULT 'active' COMMENT '账户状态',
    
    -- 索引
    INDEX idx_role (role),
    INDEX idx_status (status),
    INDEX idx_created_at (created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='用户表';


-- =========================================================
-- 2. Locations Table（地点表）
-- 用途：存储校园可预约的地点信息
-- =========================================================

CREATE TABLE Locations (
    location_id INT AUTO_INCREMENT PRIMARY KEY COMMENT '地点ID',
    location_name VARCHAR(100) NOT NULL COMMENT '地点名称',
    building VARCHAR(50) NOT NULL COMMENT '所属建筑',
    floor VARCHAR(10) DEFAULT NULL COMMENT '楼层',
    capacity INT NOT NULL DEFAULT 50 COMMENT '最大容量',
    description TEXT DEFAULT NULL COMMENT '地点描述',
    is_available BOOLEAN DEFAULT TRUE COMMENT '是否可预约',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    
    -- 索引
    INDEX idx_building (building),
    INDEX idx_available (is_available)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='地点表';


-- =========================================================
-- 3. Reservations Table（预约表）- 核心表
-- 用途：存储访客的预约记录
-- =========================================================

CREATE TABLE Reservations (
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
    
    -- 外键约束
    FOREIGN KEY (visitor_id) REFERENCES Users(user_id) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (location_id) REFERENCES Locations(location_id) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (reviewer_id) REFERENCES Users(user_id) ON DELETE SET NULL ON UPDATE CASCADE,
    
    -- 检查约束（MySQL 8.0.16+）
    CONSTRAINT chk_time_range CHECK (visit_time_end > visit_time_start),
    CONSTRAINT chk_future_date CHECK (visit_date >= CURDATE()),
    
    -- 索引
    INDEX idx_visitor (visitor_id),
    INDEX idx_status (status),
    INDEX idx_visit_date (visit_date),
    INDEX idx_location (location_id),
    INDEX idx_reviewer (reviewer_id),
    
    -- 复合索引（优化查询性能）
    INDEX idx_location_date (location_id, visit_date),
    INDEX idx_visitor_status (visitor_id, status),
    INDEX idx_location_datetime (location_id, visit_date, visit_time_start, visit_time_end),
    
    -- 全文索引（支持目的搜索）
    FULLTEXT INDEX idx_purpose_fulltext (purpose)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='预约表';


-- =========================================================
-- 4. Notifications Table（通知表）
-- 用途：存储系统通知消息
-- =========================================================

CREATE TABLE Notifications (
    notification_id INT AUTO_INCREMENT PRIMARY KEY COMMENT '通知ID',
    user_id INT NOT NULL COMMENT '接收者ID',
    reservation_id INT DEFAULT NULL COMMENT '关联预约ID',
    message TEXT NOT NULL COMMENT '通知内容',
    type ENUM('approval', 'denial', 'reminder', 'system') NOT NULL COMMENT '通知类型',
    is_read BOOLEAN DEFAULT FALSE COMMENT '是否已读',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
    
    -- 外键约束
    FOREIGN KEY (user_id) REFERENCES Users(user_id) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (reservation_id) REFERENCES Reservations(reservation_id) ON DELETE SET NULL ON UPDATE CASCADE,
    
    -- 索引
    INDEX idx_user (user_id),
    INDEX idx_reservation (reservation_id),
    INDEX idx_user_read (user_id, is_read),
    INDEX idx_created (created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='通知表';


-- =========================================================
-- 5. AuditLogs Table（审计日志表）
-- 用途：记录所有关键操作，用于审计和追溯
-- =========================================================

CREATE TABLE AuditLogs (
    log_id INT AUTO_INCREMENT PRIMARY KEY COMMENT '日志ID',
    reservation_id INT DEFAULT NULL COMMENT '预约ID',
    operator_id INT NOT NULL COMMENT '操作者ID',
    action ENUM('create', 'update', 'approve', 'deny', 'cancel', 'delete') NOT NULL COMMENT '操作类型',
    old_status VARCHAR(20) DEFAULT NULL COMMENT '旧状态',
    new_status VARCHAR(20) DEFAULT NULL COMMENT '新状态',
    details TEXT DEFAULT NULL COMMENT '详细信息',
    ip_address VARCHAR(45) DEFAULT NULL COMMENT 'IP地址',
    timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP COMMENT '操作时间',
    
    -- 外键约束
    FOREIGN KEY (reservation_id) REFERENCES Reservations(reservation_id) ON DELETE SET NULL ON UPDATE CASCADE,
    FOREIGN KEY (operator_id) REFERENCES Users(user_id) ON DELETE CASCADE ON UPDATE CASCADE,
    
    -- 索引
    INDEX idx_reservation (reservation_id),
    INDEX idx_operator (operator_id),
    INDEX idx_timestamp (timestamp),
    INDEX idx_action (action)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='审计日志表';


-- =========================================================
-- 6. CheckIns Table（签到表）
-- 用途：记录访客的实际签到签出信息
-- =========================================================

CREATE TABLE CheckIns (
    checkin_id INT AUTO_INCREMENT PRIMARY KEY COMMENT '签到ID',
    reservation_id INT NOT NULL UNIQUE COMMENT '预约ID',
    checkin_time TIMESTAMP NULL DEFAULT NULL COMMENT '签到时间',
    checkout_time TIMESTAMP NULL DEFAULT NULL COMMENT '签出时间',
    qr_code VARCHAR(100) UNIQUE DEFAULT NULL COMMENT '二维码标识',
    status ENUM('not_arrived', 'checked_in', 'checked_out') DEFAULT 'not_arrived' COMMENT '签到状态',
    notes TEXT DEFAULT NULL COMMENT '备注',
    
    -- 外键约束
    FOREIGN KEY (reservation_id) REFERENCES Reservations(reservation_id) ON DELETE CASCADE ON UPDATE CASCADE,
    
    -- 索引
    INDEX idx_status (status),
    INDEX idx_checkin_time (checkin_time)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='签到表';


-- =========================================================
-- 7. Blacklist Table（黑名单表）
-- 用途：管理被限制访问的用户
-- =========================================================

CREATE TABLE Blacklist (
    blacklist_id INT AUTO_INCREMENT PRIMARY KEY COMMENT '黑名单ID',
    user_id INT NOT NULL UNIQUE COMMENT '用户ID',
    reason TEXT NOT NULL COMMENT '封禁原因',
    banned_by INT NOT NULL COMMENT '操作人ID',
    banned_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP COMMENT '封禁时间',
    ban_until TIMESTAMP NULL DEFAULT NULL COMMENT '解禁时间（NULL表示永久）',
    is_active BOOLEAN DEFAULT TRUE COMMENT '是否生效',
    
    -- 外键约束
    FOREIGN KEY (user_id) REFERENCES Users(user_id) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (banned_by) REFERENCES Users(user_id) ON DELETE CASCADE ON UPDATE CASCADE,
    
    -- 索引
    INDEX idx_active (is_active),
    INDEX idx_ban_until (ban_until)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='黑名单表';


-- =========================================================
-- 8. SystemConfig Table（系统配置表）- 可选
-- 用途：存储系统配置参数
-- =========================================================

CREATE TABLE SystemConfig (
    config_id INT AUTO_INCREMENT PRIMARY KEY COMMENT '配置ID',
    config_key VARCHAR(50) NOT NULL UNIQUE COMMENT '配置键',
    config_value VARCHAR(255) NOT NULL COMMENT '配置值',
    description TEXT DEFAULT NULL COMMENT '描述',
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='系统配置表';


-- =========================================================
-- 插入初始配置数据
-- =========================================================

INSERT INTO SystemConfig (config_key, config_value, description) VALUES
('business_start_time', '08:00:00', '营业开始时间'),
('business_end_time', '18:00:00', '营业结束时间'),
('max_advance_days', '30', '最多提前预约天数'),
('max_duration_hours', '4', '单次预约最长时长（小时）'),
('max_daily_reservations', '2', '每人每天最多预约次数'),
('auto_approve', 'false', '是否自动审批'),
('reminder_hours_before', '24', '访问前多少小时提醒');


-- =========================================================
-- 数据库表创建完成
-- =========================================================

-- 查看所有表
SHOW TABLES;

-- 查看表结构示例
DESC Users;
DESC Reservations;
DESC Locations;

-- 显示成功信息
SELECT '✅ 数据库表创建成功！' AS Status;
SELECT '📊 共创建8个表：Users, Locations, Reservations, Notifications, AuditLogs, CheckIns, Blacklist, SystemConfig' AS Info;

-- =========================================================
-- 注意事项：
-- 1. 确保MySQL版本 >= 8.0.16（支持CHECK约束）
-- 2. 字符集使用utf8mb4，支持emoji和多语言
-- 3. 所有外键使用ON DELETE和ON UPDATE进行级联操作
-- 4. 时间戳字段自动维护created_at和updated_at
-- 5. 索引设计考虑了常见查询场景的性能优化
-- =========================================================

