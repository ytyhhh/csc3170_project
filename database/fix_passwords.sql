-- 修复所有用户的密码哈希
-- 统一使用正确的bcrypt哈希值

USE visitor_management;

-- 更新管理员密码 (admin123)
UPDATE Users SET password_hash = '$2b$12$6l0aPMO2thPw3z5u2iQqt.7UFF99u5mgh3xyen.MIugyNLYETrrqe'
WHERE username IN ('admin_test', 'staff_test');

-- 更新所有访客和工作人员密码 (password123)
UPDATE Users SET password_hash = '$2b$12$O7cxg3ihd3/kgziCxhElnuhkns2e01HUlte2OPCkYiz3o9qCEJI.G'
WHERE username IN ('zhang_parent', 'liu_parent', 'wang_parent', 
                   'chen_alumni', 'li_alumni', 'zhao_alumni',
                   'tencent_rep', 'huawei_rep', 'alibaba_rep',
                   'temp_visitor1', 'temp_visitor2', 'temp_visitor3',
                   'problem_user', 'staff_wang', 'staff_li');

-- 确认更新结果
SELECT 
    username, 
    role,
    LEFT(password_hash, 40) as pwd_hash_preview,
    CASE 
        WHEN username IN ('admin_test', 'staff_test') THEN 'admin123'
        ELSE 'password123'
    END as password
FROM Users 
WHERE role IN ('admin', 'staff', 'visitor')
ORDER BY role, username;


