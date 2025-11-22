-- =========================================================
-- CUHK(SZ) Visitor Management System - Database Schema
-- Version: 1.0
-- Date: 2025-10-30
-- Database: MySQL 8.0+
-- =========================================================

-- Drop existing database (use with caution)
-- DROP DATABASE IF EXISTS visitor_management;

-- Create database
CREATE DATABASE IF NOT EXISTS visitor_management
CHARACTER SET utf8mb4
COLLATE utf8mb4_unicode_ci;

USE visitor_management;

-- =========================================================
-- 1. Users Table
-- Purpose: Store all system users (visitors, staff, admins)
-- =========================================================

CREATE TABLE Users (
    user_id INT AUTO_INCREMENT PRIMARY KEY COMMENT 'User ID',
    username VARCHAR(50) NOT NULL UNIQUE COMMENT 'Username',
    password_hash VARCHAR(255) NOT NULL COMMENT 'Password hash',
    email VARCHAR(100) NOT NULL UNIQUE COMMENT 'Email',
    phone VARCHAR(20) NOT NULL COMMENT 'Phone number',
    role ENUM('visitor', 'staff', 'admin') NOT NULL DEFAULT 'visitor' COMMENT 'Role: visitor/staff/admin',
    affiliation VARCHAR(100) DEFAULT NULL COMMENT 'Affiliation (parent/alumni/company etc.)',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP COMMENT 'Creation time',
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT 'Update time',
    status ENUM('active', 'inactive', 'banned') DEFAULT 'active' COMMENT 'Account status',
    
    -- Indexes
    INDEX idx_role (role),
    INDEX idx_status (status),
    INDEX idx_created_at (created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Users table';


-- =========================================================
-- 2. Locations Table
-- Purpose: Store campus bookable location information
-- =========================================================

CREATE TABLE Locations (
    location_id INT AUTO_INCREMENT PRIMARY KEY COMMENT 'Location ID',
    location_name VARCHAR(100) NOT NULL COMMENT 'Location name (Chinese)',
    location_name_en VARCHAR(100) DEFAULT NULL COMMENT 'Location name (English)',
    building VARCHAR(50) NOT NULL COMMENT 'Building name (Chinese)',
    building_en VARCHAR(50) DEFAULT NULL COMMENT 'Building name (English)',
    floor VARCHAR(10) DEFAULT NULL COMMENT 'Floor',
    capacity INT NOT NULL DEFAULT 50 COMMENT 'Maximum capacity',
    description TEXT DEFAULT NULL COMMENT 'Location description (Chinese)',
    description_en TEXT DEFAULT NULL COMMENT 'Location description (English)',
    is_available BOOLEAN DEFAULT TRUE COMMENT 'Is bookable',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP COMMENT 'Creation time',
    
    -- Indexes
    INDEX idx_building (building),
    INDEX idx_available (is_available)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Locations table';


-- =========================================================
-- 3. Reservations Table - Core Table
-- Purpose: Store visitor reservation records
-- =========================================================

CREATE TABLE Reservations (
    reservation_id INT AUTO_INCREMENT PRIMARY KEY COMMENT 'Reservation ID',
    visitor_id INT NOT NULL COMMENT 'Visitor ID',
    visit_date DATE NOT NULL COMMENT 'Visit date',
    visit_time_start TIME NOT NULL COMMENT 'Start time',
    visit_time_end TIME NOT NULL COMMENT 'End time',
    location_id INT NOT NULL COMMENT 'Location ID',
    purpose VARCHAR(255) NOT NULL COMMENT 'Visit purpose',
    status ENUM('pending', 'approved', 'denied', 'cancelled', 'completed') 
        DEFAULT 'pending' COMMENT 'Reservation status',
    reviewer_id INT DEFAULT NULL COMMENT 'Reviewer ID',
    review_time TIMESTAMP NULL DEFAULT NULL COMMENT 'Review time',
    review_comment TEXT DEFAULT NULL COMMENT 'Review comment',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP COMMENT 'Creation time',
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT 'Update time',
    
    -- Foreign key constraints
    FOREIGN KEY (visitor_id) REFERENCES Users(user_id) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (location_id) REFERENCES Locations(location_id) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (reviewer_id) REFERENCES Users(user_id) ON DELETE SET NULL ON UPDATE CASCADE,
    
    -- Check constraints (MySQL 8.0.16+)
    CONSTRAINT chk_time_range CHECK (visit_time_end > visit_time_start),
    CONSTRAINT chk_future_date CHECK (visit_date >= CURDATE()),
    
    -- Indexes
    INDEX idx_visitor (visitor_id),
    INDEX idx_status (status),
    INDEX idx_visit_date (visit_date),
    INDEX idx_location (location_id),
    INDEX idx_reviewer (reviewer_id),
    
    -- Composite indexes (optimize query performance)
    INDEX idx_location_date (location_id, visit_date),
    INDEX idx_visitor_status (visitor_id, status),
    INDEX idx_location_datetime (location_id, visit_date, visit_time_start, visit_time_end),
    
    -- Full-text index (support purpose search)
    FULLTEXT INDEX idx_purpose_fulltext (purpose)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Reservations table';


-- =========================================================
-- 4. Notifications Table
-- Purpose: Store system notification messages
-- =========================================================

CREATE TABLE Notifications (
    notification_id INT AUTO_INCREMENT PRIMARY KEY COMMENT 'Notification ID',
    user_id INT NOT NULL COMMENT 'Recipient ID',
    reservation_id INT DEFAULT NULL COMMENT 'Associated reservation ID',
    message TEXT NOT NULL COMMENT 'Notification content',
    type ENUM('approval', 'denial', 'reminder', 'system') NOT NULL COMMENT 'Notification type',
    is_read BOOLEAN DEFAULT FALSE COMMENT 'Is read',
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP COMMENT 'Creation time',
    
    -- Foreign key constraints
    FOREIGN KEY (user_id) REFERENCES Users(user_id) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (reservation_id) REFERENCES Reservations(reservation_id) ON DELETE SET NULL ON UPDATE CASCADE,
    
    -- Indexes
    INDEX idx_user (user_id),
    INDEX idx_reservation (reservation_id),
    INDEX idx_user_read (user_id, is_read),
    INDEX idx_created (created_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Notifications table';


-- =========================================================
-- 5. AuditLogs Table
-- Purpose: Record all critical operations for auditing and tracing
-- =========================================================

CREATE TABLE AuditLogs (
    log_id INT AUTO_INCREMENT PRIMARY KEY COMMENT 'Log ID',
    reservation_id INT DEFAULT NULL COMMENT 'Reservation ID',
    operator_id INT NOT NULL COMMENT 'Operator ID',
    action ENUM('create', 'update', 'approve', 'deny', 'cancel', 'delete') NOT NULL COMMENT 'Action type',
    old_status VARCHAR(20) DEFAULT NULL COMMENT 'Old status',
    new_status VARCHAR(20) DEFAULT NULL COMMENT 'New status',
    details TEXT DEFAULT NULL COMMENT 'Detailed information',
    ip_address VARCHAR(45) DEFAULT NULL COMMENT 'IP address',
    timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP COMMENT 'Operation time',
    
    -- Foreign key constraints
    FOREIGN KEY (reservation_id) REFERENCES Reservations(reservation_id) ON DELETE SET NULL ON UPDATE CASCADE,
    FOREIGN KEY (operator_id) REFERENCES Users(user_id) ON DELETE CASCADE ON UPDATE CASCADE,
    
    -- Indexes
    INDEX idx_reservation (reservation_id),
    INDEX idx_operator (operator_id),
    INDEX idx_timestamp (timestamp),
    INDEX idx_action (action)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Audit logs table';


-- =========================================================
-- 6. CheckIns Table
-- Purpose: Record actual visitor check-in and check-out information
-- =========================================================

CREATE TABLE CheckIns (
    checkin_id INT AUTO_INCREMENT PRIMARY KEY COMMENT 'Check-in ID',
    reservation_id INT NOT NULL UNIQUE COMMENT 'Reservation ID',
    checkin_time TIMESTAMP NULL DEFAULT NULL COMMENT 'Check-in time',
    checkout_time TIMESTAMP NULL DEFAULT NULL COMMENT 'Check-out time',
    qr_code VARCHAR(100) UNIQUE DEFAULT NULL COMMENT 'QR code identifier',
    status ENUM('not_arrived', 'checked_in', 'checked_out') DEFAULT 'not_arrived' COMMENT 'Check-in status',
    notes TEXT DEFAULT NULL COMMENT 'Notes',
    
    -- Foreign key constraints
    FOREIGN KEY (reservation_id) REFERENCES Reservations(reservation_id) ON DELETE CASCADE ON UPDATE CASCADE,
    
    -- Indexes
    INDEX idx_status (status),
    INDEX idx_checkin_time (checkin_time)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Check-ins table';


-- =========================================================
-- 7. Blacklist Table
-- Purpose: Manage users with restricted access
-- =========================================================

CREATE TABLE Blacklist (
    blacklist_id INT AUTO_INCREMENT PRIMARY KEY COMMENT 'Blacklist ID',
    user_id INT NOT NULL UNIQUE COMMENT 'User ID',
    reason TEXT NOT NULL COMMENT 'Ban reason',
    banned_by INT NOT NULL COMMENT 'Operator ID',
    banned_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP COMMENT 'Ban time',
    ban_until TIMESTAMP NULL DEFAULT NULL COMMENT 'Unban time (NULL means permanent)',
    is_active BOOLEAN DEFAULT TRUE COMMENT 'Is active',
    
    -- Foreign key constraints
    FOREIGN KEY (user_id) REFERENCES Users(user_id) ON DELETE CASCADE ON UPDATE CASCADE,
    FOREIGN KEY (banned_by) REFERENCES Users(user_id) ON DELETE CASCADE ON UPDATE CASCADE,
    
    -- Indexes
    INDEX idx_active (is_active),
    INDEX idx_ban_until (ban_until)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Blacklist table';


-- =========================================================
-- 8. SystemConfig Table - Optional
-- Purpose: Store system configuration parameters
-- =========================================================

CREATE TABLE SystemConfig (
    config_id INT AUTO_INCREMENT PRIMARY KEY COMMENT 'Config ID',
    config_key VARCHAR(50) NOT NULL UNIQUE COMMENT 'Config key',
    config_value VARCHAR(255) NOT NULL COMMENT 'Config value',
    description TEXT DEFAULT NULL COMMENT 'Description',
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT 'Update time'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='System configuration table';


-- =========================================================
-- Insert initial configuration data
-- =========================================================

INSERT INTO SystemConfig (config_key, config_value, description) VALUES
('business_start_time', '08:00:00', 'Business start time'),
('business_end_time', '18:00:00', 'Business end time'),
('max_advance_days', '30', 'Maximum advance booking days'),
('max_duration_hours', '4', 'Maximum reservation duration (hours)'),
('max_daily_reservations', '2', 'Maximum daily reservations per person'),
('auto_approve', 'false', 'Auto-approve reservations'),
('reminder_hours_before', '24', 'Reminder hours before visit');


-- =========================================================
-- Database table creation completed
-- =========================================================

-- Show all tables
SHOW TABLES;

-- Show table structure examples
DESC Users;
DESC Reservations;
DESC Locations;

-- Display success messages
SELECT '✅ Database tables created successfully!' AS Status;
SELECT '📊 8 tables created: Users, Locations, Reservations, Notifications, AuditLogs, CheckIns, Blacklist, SystemConfig' AS Info;

-- =========================================================
-- Important Notes:
-- 1. MySQL version >= 8.0.16 required (for CHECK constraints support)
-- 2. Character set utf8mb4 supports emoji and multilingual content
-- 3. All foreign keys use ON DELETE and ON UPDATE for cascade operations
-- 4. Timestamp fields auto-maintain created_at and updated_at
-- 5. Index design optimized for common query scenarios
-- =========================================================

