-- 04_views_for_tableau.sql
-- Три VIEW з чистими даними для Tableau та наступних запитів.
-- Рішення описані в docs/data_quality_issues.md.

-- orders_clean: без дублікатів, відстань 0-50 км, час доставки 0-300 хв (NULL лишаємо для скасованих),
-- регістр оплати виправлено, знижка ABS, додано місто, кухню, комісію, дату, дохід сервісу, is_late.

CREATE OR REPLACE VIEW `yizhaporuch.orders_clean` AS
WITH dedup AS (
  SELECT *,
    ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY order_datetime) AS rn
  FROM `yizhaporuch.orders`
)
SELECT
  d.* EXCEPT (rn)
    REPLACE (LOWER(TRIM(d.payment_method)) AS payment_method,
             ABS(d.discount_uah) AS discount_uah),
  r.city,
  r.cuisine,
  r.commission_rate,
  DATE(d.order_datetime) AS order_date,
  IF(d.status = 'delivered',
     d.subtotal_uah * r.commission_rate + d.delivery_fee_uah - ABS(d.discount_uah),
     NULL) AS platform_revenue,
  IF(d.status = 'delivered',
     IF(d.delivery_time_min > d.promised_time_min, 1, 0),
     NULL) AS is_late
FROM dedup d
JOIN `yizhaporuch.restaurants` r ON r.restaurant_id = d.restaurant_id
WHERE d.rn = 1
  AND d.distance_km > 0 AND d.distance_km <= 50
  AND (d.delivery_time_min IS NULL OR d.delivery_time_min BETWEEN 0 AND 300);

-- customers_clean: без дублікатів, 5 міст, gender unknown, вік 16-90 або NULL.
CREATE OR REPLACE VIEW `yizhaporuch.customers_clean` AS
WITH customers_dedup AS (
  SELECT *,
    ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY signup_date) AS rn
  FROM `yizhaporuch.customers`
)
SELECT
  customer_id,
  signup_date,
  CASE
    WHEN LOWER(TRIM(city)) IN ('kyiv', 'kiev') THEN 'Kyiv'
    WHEN LOWER(TRIM(city)) IN ('lviv', 'lvov') THEN 'Lviv'
    WHEN LOWER(TRIM(city)) IN ('odesa', 'odessa') THEN 'Odesa'
    WHEN LOWER(TRIM(city)) IN ('kharkiv', 'kharkov') THEN 'Kharkiv'
    WHEN LOWER(TRIM(city)) IN ('dnipro', 'dnepr') THEN 'Dnipro'
  END AS city,
  IF(age BETWEEN 16 AND 90, age, NULL) AS age,
  COALESCE(gender, 'unknown') AS gender,
  acquisition_channel,
  device_os,
  loyalty_member
FROM customers_dedup
WHERE rn = 1;

-- couriers_clean: vehicle_type NULL -> 'unknown'.
CREATE OR REPLACE VIEW `yizhaporuch.couriers_clean` AS
SELECT * REPLACE (COALESCE(vehicle_type, 'unknown') AS vehicle_type)
FROM `yizhaporuch.couriers`;

-- Перевірка: кількість рядків у трьох VIEW (очікувано 54 899, 7 000, 375).
SELECT 'orders_clean' AS view_name, COUNT(*) AS row_count FROM `yizhaporuch.orders_clean`
UNION ALL SELECT 'customers_clean', COUNT(*) FROM `yizhaporuch.customers_clean`
UNION ALL SELECT 'couriers_clean', COUNT(*) FROM `yizhaporuch.couriers_clean`;

-- Результат: orders_clean 54 899, customers_clean 7 000, couriers_clean 375 рядків.

-- Row	view_name	    row_count
-- 1	orders_clean	54899
-- 2	customers_clean	7000
-- 3	couriers_clean	375	