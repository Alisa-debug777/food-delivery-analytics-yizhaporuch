-- 01_load.sql
-- Завантаження: 9 CSV завантажено через BigQuery Console
-- (Create table -> Upload, Auto detect, Header rows to skip = 1).
-- Dataset: yizhaporuch, регіон EU.

-- Перевірка: кількість рядків у кожній таблиці має збігатися з даними завдання.

SELECT 'cities' AS table_name, COUNT(*) AS row_count FROM `yizhaporuch.cities`
UNION ALL SELECT 'couriers', COUNT(*) FROM `yizhaporuch.couriers`
UNION ALL SELECT 'restaurants', COUNT(*) FROM `yizhaporuch.restaurants`
UNION ALL SELECT 'marketing_spend', COUNT(*) FROM `yizhaporuch.marketing_spend`
UNION ALL SELECT 'new_orders', COUNT(*) FROM `yizhaporuch.new_orders`
UNION ALL SELECT 'weather_daily', COUNT(*) FROM `yizhaporuch.weather_daily`
UNION ALL SELECT 'customers', COUNT(*) FROM `yizhaporuch.customers`
UNION ALL SELECT 'ab_test_sessions', COUNT(*) FROM `yizhaporuch.ab_test_sessions`
UNION ALL SELECT 'orders', COUNT(*) FROM `yizhaporuch.orders`;

-- Результат: усі 9 таблиць завантажені, кількість рядків збігається з даними завдання

-- Row	table_name	row_count
-- 1	cities	5
-- 2	couriers	375
-- 3	restaurants	186
-- 4	marketing_spend	480
-- 5	new_orders	300
-- 6	weather_daily	3798
-- 7	customers	7025
-- 8	ab_test_sessions	32000
-- 9	orders	55078


-- Типи колонок перевірено через INFORMATION_SCHEMA.COLUMNS:
-- order_datetime = TIMESTAMP, signup_date = DATE, суми та час = FLOAT64/INT64, ID = STRING.
