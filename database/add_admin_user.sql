-- =====================================================
-- 创建管理账号脚本
-- 说明：只创建1个admin和1个staff账号
-- =====================================================

USE visitor_management;

-- ================== 管理员账号 ==================

-- 删除已存在的管理员账号（如果有）
DELETE FROM Users WHERE username = 'admin_test';
DELETE FROM Users WHERE email = 'admin@cuhk.edu.cn';

-- 插入管理员账号
-- 用户名: admin_test
-- 密码: admin123 (bcrypt加密)
INSERT INTO Users (username, password_hash, email, phone, affiliation, role, created_at)
VALUES (
    'admin_test',
    '$2b$12$6l0aPMO2thPw3z5u2iQqt.7UFF99u5mgh3xyen.MIugyNLYETrrqe',
    'admin@cuhk.edu.cn',
    '13800138000',
    'CUHK-Shenzhen Administration',
    'admin',
    NOW()
);

-- ================== 工作人员账号 ==================

-- 删除已存在的工作人员账号（如果有）
DELETE FROM Users WHERE username = 'staff_test';
DELETE FROM Users WHERE email = 'staff@cuhk.edu.cn';

-- 插入工作人员账号
-- 用户名: staff_test
-- 密码: admin123 (bcrypt加密)
INSERT INTO Users (username, password_hash, email, phone, affiliation, role, created_at)
VALUES (
    'staff_test',
    '$2b$12$6l0aPMO2thPw3z5u2iQqt.7UFF99u5mgh3xyen.MIugyNLYETrrqe',
    'staff@cuhk.edu.cn',
    '13800138001',
    'CUHK-Shenzhen Staff',
    'staff',
    NOW()
);

-- ================== 确认创建结果 ==================

-- 显示所有管理员和工作人员
SELECT 
    user_id, 
    username, 
    email, 
    phone, 
    role,
    LEFT(password_hash, 30) as pwd_preview,
    created_at 
FROM Users 
WHERE role IN ('admin', 'staff')
ORDER BY role, username;

-- 总结
SELECT 
    role,
    COUNT(*) as count
FROM Users 
WHERE role IN ('admin', 'staff')
GROUP BY role;
