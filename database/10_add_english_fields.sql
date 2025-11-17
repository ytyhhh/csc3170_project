-- =========================================================
-- 为地点表添加英文字段
-- =========================================================

USE visitor_management;

-- 添加英文字段
ALTER TABLE Locations 
ADD COLUMN location_name_en VARCHAR(100) DEFAULT NULL COMMENT '地点英文名称' AFTER location_name,
ADD COLUMN building_en VARCHAR(50) DEFAULT NULL COMMENT '所属建筑英文名称' AFTER building,
ADD COLUMN description_en TEXT DEFAULT NULL COMMENT '地点英文描述' AFTER description;

-- 更新现有数据，添加英文翻译
UPDATE Locations SET 
    location_name_en = 'Daoyuan Building Conference Room 201',
    building_en = 'Daoyuan Building',
    description_en = 'Conference room for medium-sized meetings'
WHERE location_name = '道远楼会议室201';

UPDATE Locations SET 
    location_name_en = 'Daoyuan Building Conference Room 302',
    building_en = 'Daoyuan Building',
    description_en = 'Small conference room'
WHERE location_name = '道远楼会议室302';

UPDATE Locations SET 
    location_name_en = 'Teaching Building Lecture Hall 101',
    building_en = 'Teaching Building',
    description_en = 'Large lecture hall'
WHERE location_name = '教学楼大讲堂101';

UPDATE Locations SET 
    location_name_en = 'Teaching Building Small Classroom 205',
    building_en = 'Teaching Building',
    description_en = 'Small classroom for group discussions'
WHERE location_name = '教学楼小教室205';

UPDATE Locations SET 
    location_name_en = 'Conference Building VIP Room',
    building_en = 'Conference Building',
    description_en = 'High-end conference room'
WHERE location_name = '会议楼贵宾室';

UPDATE Locations SET 
    location_name_en = 'Conference Building Multi-functional Hall',
    building_en = 'Conference Building',
    description_en = 'Multi-functional conference hall'
WHERE location_name = '会议楼多功能厅';

UPDATE Locations SET 
    location_name_en = 'Library Discussion Room A',
    building_en = 'Library',
    description_en = 'Quiet discussion room'
WHERE location_name = '图书馆研讨室A';

UPDATE Locations SET 
    location_name_en = 'Library Discussion Room B',
    building_en = 'Library',
    description_en = 'Discussion room for small groups'
WHERE location_name = '图书馆研讨室B';

UPDATE Locations SET 
    location_name_en = 'Gymnasium Activity Room',
    building_en = 'Gymnasium',
    description_en = 'Indoor activity space'
WHERE location_name = '体育馆活动室';

UPDATE Locations SET 
    location_name_en = 'Gymnasium Fitness Center',
    building_en = 'Gymnasium',
    description_en = 'Equipped fitness facility'
WHERE location_name = '体育馆健身房';

UPDATE Locations SET 
    location_name_en = 'Research Building Lab 301',
    building_en = 'Research Building',
    description_en = 'Research laboratory'
WHERE location_name = '科研楼实验室301';

UPDATE Locations SET 
    location_name_en = 'Potato Tower Observation Deck',
    building_en = 'Potato Tower',
    description_en = 'Campus landmark, observation platform'
WHERE location_name = '薯塔观景台';

UPDATE Locations SET 
    location_name_en = 'Yifu College Activity Room',
    building_en = 'Yifu College',
    description_en = 'College activity space'
WHERE location_name = '逸夫书院活动室';

UPDATE Locations SET 
    location_name_en = 'Upper Campus Garden',
    building_en = 'Upper Campus',
    description_en = 'Outdoor garden area (currently unavailable)'
WHERE location_name = '上园花园';

UPDATE Locations SET 
    location_name_en = 'Music Academy Concert Hall',
    building_en = 'Music Academy',
    description_en = 'Professional concert venue (currently unavailable)'
WHERE location_name = '音乐学院音乐厅';

-- 验证更新
SELECT location_id, location_name, location_name_en, building, building_en 
FROM Locations 
ORDER BY location_id;

-- 显示统计信息
SELECT 
    COUNT(*) AS total_locations,
    SUM(CASE WHEN location_name_en IS NOT NULL THEN 1 ELSE 0 END) AS locations_with_english,
    SUM(CASE WHEN building_en IS NOT NULL THEN 1 ELSE 0 END) AS buildings_with_english
FROM Locations;

