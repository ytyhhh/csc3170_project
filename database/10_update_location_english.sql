-- =========================================================
-- 更新地点表的英文数据（基于实际地点名称）
-- =========================================================

USE visitor_management;

-- 更新地点的英文名称和建筑名称
UPDATE Locations SET 
    location_name_en = 'Daoyuan Building',
    building_en = 'Daoyuan Building',
    description_en = 'Conference and meeting rooms'
WHERE location_name = '道远楼';

UPDATE Locations SET 
    location_name_en = 'Teaching Building',
    building_en = 'Teaching Building',
    description_en = 'Lecture halls and classrooms'
WHERE location_name = '教学楼';

UPDATE Locations SET 
    location_name_en = 'Conference Building',
    building_en = 'Conference Building',
    description_en = 'Conference and meeting facilities'
WHERE location_name = '会议楼';

UPDATE Locations SET 
    location_name_en = 'Library',
    building_en = 'Library',
    description_en = 'Study and discussion rooms'
WHERE location_name = '图书馆';

UPDATE Locations SET 
    location_name_en = 'Gymnasium',
    building_en = 'Gymnasium',
    description_en = 'Sports and fitness facilities'
WHERE location_name = '体育馆';

UPDATE Locations SET 
    location_name_en = 'Research Building',
    building_en = 'Research Building',
    description_en = 'Research laboratories'
WHERE location_name = '科研楼';

UPDATE Locations SET 
    location_name_en = 'Potato Tower',
    building_en = 'Potato Tower',
    description_en = 'Campus landmark and observation deck'
WHERE location_name = '薯塔';

UPDATE Locations SET 
    location_name_en = 'Yifu College',
    building_en = 'Yifu College',
    description_en = 'College activity spaces'
WHERE location_name = '逸夫书院';

UPDATE Locations SET 
    location_name_en = 'Upper Campus',
    building_en = 'Upper Campus',
    description_en = 'Garden area (currently unavailable)'
WHERE location_name = '上园';

UPDATE Locations SET 
    location_name_en = 'Music Academy',
    building_en = 'Music Academy',
    description_en = 'Concert hall and music facilities (currently unavailable)'
WHERE location_name = '音乐学院';

UPDATE Locations SET 
    location_name_en = 'Medical School',
    building_en = 'Medical School',
    description_en = 'Medical facilities (currently unavailable)'
WHERE location_name = '医学院';

-- 验证更新
SELECT location_id, location_name, location_name_en, building, building_en, is_available
FROM Locations 
ORDER BY location_id;

-- 显示统计信息
SELECT 
    COUNT(*) AS total_locations,
    SUM(CASE WHEN location_name_en IS NOT NULL THEN 1 ELSE 0 END) AS locations_with_english,
    SUM(CASE WHEN building_en IS NOT NULL THEN 1 ELSE 0 END) AS buildings_with_english
FROM Locations;

