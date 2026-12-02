-- Перевірка 1а. Пропуски (NULL) у кожній колонці orders: один рядок на колонку.
SELECT column_name, null_count
FROM (
  SELECT
    COUNTIF(order_id IS NULL) AS order_id,
    COUNTIF(customer_id IS NULL) AS customer_id,
    COUNTIF(restaurant_id IS NULL) AS restaurant_id,
    COUNTIF(courier_id IS NULL) AS courier_id,
    COUNTIF(order_datetime IS NULL) AS order_datetime,
    COUNTIF(platform IS NULL) AS platform,
    COUNTIF(payment_method IS NULL) AS payment_method,
    COUNTIF(items_count IS NULL) AS items_count,
    COUNTIF(subtotal_uah IS NULL) AS subtotal_uah,
    COUNTIF(discount_uah IS NULL) AS discount_uah,
    COUNTIF(delivery_fee_uah IS NULL) AS delivery_fee_uah,
    COUNTIF(total_uah IS NULL) AS total_uah,
    COUNTIF(tip_uah IS NULL) AS tip_uah,
    COUNTIF(promo_code IS NULL) AS promo_code,
    COUNTIF(distance_km IS NULL) AS distance_km,
    COUNTIF(status IS NULL) AS status,
    COUNTIF(cancel_reason IS NULL) AS cancel_reason,
    COUNTIF(prep_time_min IS NULL) AS prep_time_min,
    COUNTIF(promised_time_min IS NULL) AS promised_time_min,
    COUNTIF(delivery_time_min IS NULL) AS delivery_time_min,
    COUNTIF(customer_rating IS NULL) AS customer_rating
  FROM `yizhaporuch.orders`
)
UNPIVOT(null_count FOR column_name IN (
  order_id, customer_id, restaurant_id, courier_id, order_datetime, platform,
  payment_method, items_count, subtotal_uah, discount_uah, delivery_fee_uah,
  total_uah, tip_uah, promo_code, distance_km, status, cancel_reason,
  prep_time_min, promised_time_min, delivery_time_min, customer_rating))
ORDER BY null_count DESC;


-- Результат (55 078 рядків): cancel_reason 52 829 NULL, promo_code 44 091, customer_rating 31 447,
-- prep_time_min 2 249, delivery_time_min 2 249, courier_id 344; в усіх інших колонках 0.
-- Висновок: cancel_reason, promo_code, customer_rating, підтверджено запитом 1в prep_time_min і delivery_time_min = норма;
-- courier_id перевіряється запитом 1в.

-- Row	column_name	      null_count
-- 1	cancel_reason	  52829
-- 2	promo_code	      44091
-- 3	customer_rating	  31447
-- 4	prep_time_min	  2249
-- 5	delivery_time_min 2249
-- 6	courier_id	      344
-- 7	order_id	      0
-- 8	customer_id	      0
-- 9	restaurant_id	  0
-- 10	order_datetime	  0
-- 11	platform	      0
-- 12	payment_method	  0
-- 13	items_count	      0
-- 14	subtotal_uah	  0
-- 15	discount_uah	  0
-- 16	delivery_fee_uah  0
-- 17	total_uah	      0
-- 18	tip_uah	          0
-- 19	distance_km	      0
-- 20	status	          0
-- 21	promised_time_min 0

-- Перевірка 1б. Пропуски (NULL) у кожній колонці customers: один рядок на колонку.
SELECT column_name, null_count
FROM (
  SELECT
    COUNTIF(customer_id IS NULL) AS customer_id,
    COUNTIF(signup_date IS NULL) AS signup_date,
    COUNTIF(city IS NULL) AS city,
    COUNTIF(age IS NULL) AS age,
    COUNTIF(gender IS NULL) AS gender,
    COUNTIF(acquisition_channel IS NULL) AS acquisition_channel,
    COUNTIF(device_os IS NULL) AS device_os,
    COUNTIF(loyalty_member IS NULL) AS loyalty_member
  FROM `yizhaporuch.customers`
)
UNPIVOT(null_count FOR column_name IN (
  customer_id, signup_date, city, age, gender,
  acquisition_channel, device_os, loyalty_member))
ORDER BY null_count DESC;

-- Результат (7 025 рядків): gender 563 NULL, age 382 NULL, решта колонок 0.
-- Висновок: age = помилка (залишаємо NULL, у Python заповнимо медіаною), gender = замінюємо на 'unknown'.

-- Row	column_name	          null_count
-- 1	gender	              563
-- 2	age	                  382
-- 3	customer_id	          0
-- 4	signup_date	          0
-- 5	city	              0
-- 6	acquisition_channel	  0
-- 7	device_os	          0
-- 8	loyalty_member	      0


-- Перевірка 1в. Чи збігаються пропуски з типом замовлення (статус, причина, час, кур'єр).
SELECT
  status,
  COUNT(*) AS orders,
  COUNTIF(cancel_reason IS NULL) AS no_reason,
  COUNTIF(delivery_time_min IS NULL) AS no_delivery_time,
  COUNTIF(prep_time_min IS NULL) AS no_prep_time,
  COUNTIF(courier_id IS NULL) AS no_courier
FROM `yizhaporuch.orders`
GROUP BY status
ORDER BY orders DESC;

-- Результат: delivered 52 829 / cancelled 2 249. Пропуски delivery_time_min, prep_time_min (по 2 249)
-- і courier_id (344) є лише в cancelled; cancel_reason порожній лише в delivered.
-- Висновок: усі пропуски в orders = норма (скасоване замовлення не готувалось і не доставлялось;
-- у 344 скасованих кур'єра ще не призначили). status містить лише 2 значення.

-- Row	status	    orders	no_reason	no_delivery_time	no_prep_time	no_courier
-- 1	delivered	52829	52829	       0	              0	            0
-- 2	cancelled	2249	0	           2249	              2249	        344


-- Перевірка 1г. Чи збігається відсутність кур'єра з причиною скасування courier_not_found.
SELECT
  cancel_reason,
  COUNT(*) AS cnt,
  COUNTIF(courier_id IS NULL) AS no_courier
FROM `yizhaporuch.orders`
WHERE status = 'cancelled'
GROUP BY cancel_reason
ORDER BY cnt DESC;

-- Результат: courier_not_found = 344 замовлення, і в усіх 344 courier_id порожній;
-- customer_changed_mind 923, long_wait 653, restaurant_closed 329 мають кур'єра (no_courier = 0).
-- Висновок: 344 порожніх courier_id повністю пояснюються причиною скасування courier_not_found.

-- Row	cancel_reason	cnt	no_courier
-- 1	customer_changed_mind	923	0
-- 2	long_wait	653	0
-- 3	courier_not_found	344	344
-- 4	restaurant_closed	329	0	

-- Перевірка 2а. Дублікати order_id в orders:
-- скільки всього рядків, скільки унікальних order_id, скільки зайвих копій.
SELECT
  COUNT(*) AS total_rows,
  COUNT(DISTINCT order_id) AS unique_order_ids,
  COUNT(*) - COUNT(DISTINCT order_id) AS extra_rows
FROM `yizhaporuch.orders`;

-- Результат: 55 078 рядків, 54 938 унікальних order_id, 140 зайвих копій.

-- Row	total_rows	unique_order_ids	extra_rows
-- 1	55078	    54938	            140


-- Перевірка 2б. Дублікати customer_id в customers.
SELECT
  COUNT(*) AS total_rows,
  COUNT(DISTINCT customer_id) AS unique_customer_ids,
  COUNT(*) - COUNT(DISTINCT customer_id) AS extra_rows
FROM `yizhaporuch.customers`;

-- Результат: 7 025 рядків, 7 000 унікальних customer_id, 25 зайвих копій.

-- Row	total_rows	unique_customer_ids	extra_rows
-- 1	7025	    7000	            25


-- Перевірка 2в. Чи дублікати повні (всі колонки однакові), чи лише ключ збігається.
-- Якщо unique_full_rows = unique_order_ids, то це повні дублікати, їх можна безпечно видалити.
SELECT
  (SELECT COUNT(*) FROM (SELECT DISTINCT * FROM `yizhaporuch.orders`)) AS unique_full_rows,
  (SELECT COUNT(DISTINCT order_id) FROM `yizhaporuch.orders`) AS unique_order_ids;

-- Результат: унікальних повних рядків 54 938 = унікальних order_id 54 938.
-- Висновок: усі 140 дублікатів в orders повні, видаляємо через ROW_NUMBER() (залишаємо rn = 1).

-- Row	unique_full_rows	unique_order_ids
-- 1	54938	            54938	


-- Перевірка 2г. Чи дублікати customers повні (всі колонки однакові)?
-- Якщо unique_full_rows = unique_customer_ids, копії повні.
SELECT
  (SELECT COUNT(*) FROM (SELECT DISTINCT * FROM `yizhaporuch.customers`)) AS unique_full_rows,
  (SELECT COUNT(DISTINCT customer_id) FROM `yizhaporuch.customers`) AS unique_customer_ids;

-- Результат: унікальних повних рядків 7 000 = унікальних customer_id 7 000.
-- Висновок: усі 25 дублікатів у customers повні, видаляємо (залишаємо один рядок на customer_id).

-- Row	unique_full_rows	unique_customer_ids
-- 1	7000	            7000	


-- Перевірка 3. Діапазони значень (мінімум і максимум) ключових колонок.
-- Шукаємо неможливі значення: від'ємні суми, нульова або завелика відстань, вік поза 16-90, дати поза 2024-2025.
SELECT 'orders.order_datetime' AS column_name, CAST(MIN(order_datetime) AS STRING) AS min_value, CAST(MAX(order_datetime) AS STRING) AS max_value FROM `yizhaporuch.orders`
UNION ALL SELECT 'orders.items_count', CAST(MIN(items_count) AS STRING), CAST(MAX(items_count) AS STRING) FROM `yizhaporuch.orders`
UNION ALL SELECT 'orders.subtotal_uah', CAST(MIN(subtotal_uah) AS STRING), CAST(MAX(subtotal_uah) AS STRING) FROM `yizhaporuch.orders`
UNION ALL SELECT 'orders.discount_uah', CAST(MIN(discount_uah) AS STRING), CAST(MAX(discount_uah) AS STRING) FROM `yizhaporuch.orders`
UNION ALL SELECT 'orders.delivery_fee_uah', CAST(MIN(delivery_fee_uah) AS STRING), CAST(MAX(delivery_fee_uah) AS STRING) FROM `yizhaporuch.orders`
UNION ALL SELECT 'orders.total_uah', CAST(MIN(total_uah) AS STRING), CAST(MAX(total_uah) AS STRING) FROM `yizhaporuch.orders`
UNION ALL SELECT 'orders.tip_uah', CAST(MIN(tip_uah) AS STRING), CAST(MAX(tip_uah) AS STRING) FROM `yizhaporuch.orders`
UNION ALL SELECT 'orders.distance_km', CAST(MIN(distance_km) AS STRING), CAST(MAX(distance_km) AS STRING) FROM `yizhaporuch.orders`
UNION ALL SELECT 'orders.prep_time_min', CAST(MIN(prep_time_min) AS STRING), CAST(MAX(prep_time_min) AS STRING) FROM `yizhaporuch.orders`
UNION ALL SELECT 'orders.promised_time_min', CAST(MIN(promised_time_min) AS STRING), CAST(MAX(promised_time_min) AS STRING) FROM `yizhaporuch.orders`
UNION ALL SELECT 'orders.delivery_time_min', CAST(MIN(delivery_time_min) AS STRING), CAST(MAX(delivery_time_min) AS STRING) FROM `yizhaporuch.orders`
UNION ALL SELECT 'orders.customer_rating', CAST(MIN(customer_rating) AS STRING), CAST(MAX(customer_rating) AS STRING) FROM `yizhaporuch.orders`
UNION ALL SELECT 'customers.signup_date', CAST(MIN(signup_date) AS STRING), CAST(MAX(signup_date) AS STRING) FROM `yizhaporuch.customers`
UNION ALL SELECT 'customers.age', CAST(MIN(age) AS STRING), CAST(MAX(age) AS STRING) FROM `yizhaporuch.customers`
UNION ALL SELECT 'couriers.hire_date', CAST(MIN(hire_date) AS STRING), CAST(MAX(hire_date) AS STRING) FROM `yizhaporuch.couriers`
UNION ALL SELECT 'couriers.courier_age', CAST(MIN(courier_age) AS STRING), CAST(MAX(courier_age) AS STRING) FROM `yizhaporuch.couriers`;

-- Результат: у нормі order_datetime (2024-01-01..2025-12-31), items_count, subtotal, total, tip,
-- delivery_fee, prep_time, promised_time, customer_rating, signup_date, hire_date, courier_age.
-- Неможливі значення: discount_uah min -150; distance_km min 0 і max 392.24;
-- delivery_time_min min -30 і max 890; customers.age min 0 і max 150.

-- Row	column_name	min_value	max_value
-- 1	orders.order_datetime	2024-01-01 00:59:40+00	2025-12-31 23:59:41+00
-- 2	orders.items_count	1	9
-- 3	orders.subtotal_uah	61	4261
-- 4	orders.discount_uah	-150	381
-- 5	orders.delivery_fee_uah	0	100
-- 6	orders.total_uah	71	4261
-- 7	orders.tip_uah	0	100
-- 8	orders.distance_km	0	392.24
-- 9	orders.prep_time_min	3	65.8
-- 10	orders.promised_time_min	30	80
-- 11	orders.delivery_time_min	-30	890
-- 12	orders.customer_rating	1	5
-- 13	customers.signup_date	2023-06-02	2025-12-19
-- 14	customers.age	0	150
-- 15	couriers.hire_date	2023-06-04	2025-11-16
-- 16	couriers.courier_age	18	55


-- Перевірка 3б. Скільки рядків orders з неможливими значеннями (у сирій таблиці, разом з дублікатами).
SELECT
  COUNTIF(discount_uah < 0) AS discount_negative,
  COUNTIF(distance_km = 0) AS distance_zero,
  COUNTIF(distance_km > 50) AS distance_over_50,
  COUNTIF(delivery_time_min < 0) AS delivery_negative,
  COUNTIF(delivery_time_min > 300) AS delivery_over_300
FROM `yizhaporuch.orders`;

-- Результат (сира таблиця, з дублікатами): discount_uah < 0: 6; distance_km = 0: 12; distance_km > 50: 8;
-- delivery_time_min < 0: 4; delivery_time_min > 300: 15.

-- Row	discount_negative	distance_zero	distance_over_50	delivery_negative	delivery_over_300
-- 1	6	                12	            8	                4	                15

-- Перевірка 3в. Скільки рядків customers з неможливим віком.
SELECT
  COUNTIF(age < 16) AS age_under_16,
  COUNTIF(age > 90) AS age_over_90
FROM `yizhaporuch.customers`;

-- Результат: age < 16: 3; age > 90: 3 (разом 6 клієнтів з неможливим віком).

-- Row	age_under_16	age_over_90
-- 1	3	            3


-- Перевірка 4а. Усі значення payment_method з кількістю (шукаємо різний регістр і пробіли).
SELECT payment_method, COUNT(*) AS cnt
FROM `yizhaporuch.orders`
GROUP BY payment_method
ORDER BY cnt DESC;

-- Результат: 16 варіантів замість 4 (card, google_pay, apple_pay, cash у різному регістрі та з пробілом наприкінці).
-- Чистих значень 54 478, з помилками написання 600 рядків (сира таблиця, з дублікатами).
-- Рішення: LOWER(TRIM(payment_method)) дасть рівно 4 значення.

-- Row	payment_method	cnt
-- 1	card	24715
-- 2	google_pay	11431
-- 3	apple_pay	10238
-- 4	cash	8094
-- 5	CARD	101
-- 6	card 	86
-- 7	Card	80
-- 8	apple_pay 	45
-- 9	Apple_pay	45
-- 10	GOOGLE_PAY	40
-- 11	APPLE_PAY	37
-- 12	google_pay 	35
-- 13	Google_pay	34
-- 14	CASH	33
-- 15	Cash	33
-- 16	cash 	31	

-- Перевірка 4б. Усі значення customers.city з кількістю (шукаємо Kiev, kyiv, Odessa тощо).
SELECT city, COUNT(*) AS cnt
FROM `yizhaporuch.customers`
GROUP BY city
ORDER BY cnt DESC;

-- Результат: 18 варіантів замість 5 (сира таблиця, 7 025 рядків).
-- Тільки регістр/пробіли (KYIV, ' Kyiv', kyiv, odesa, dnipro, 'Lviv ', lviv, kharkiv): 138 рядків.
-- Інше написання (Odessa 25, Kharkov 13, Kiev 13, Lvov 13, Dnepr 10): 74 рядки.
-- Рішення: LOWER(TRIM(city)) + CASE (kiev -> Kyiv, odessa -> Odesa, kharkov -> Kharkiv, lvov -> Lviv, dnepr -> Dnipro).

-- Row	city	cnt
-- 1	Kyiv	2797
-- 2	Lviv	1225
-- 3	Odesa	1045
-- 4	Kharkiv	894
-- 5	Dnipro	852
-- 6	KYIV	27
-- 7	Odessa	25
-- c8	 Kyiv	19
-- 9	odesa	19
-- 10	dnipro	17
-- 11	kyiv	16
-- 12	Lviv 	15
-- 13	Kharkov	13
-- 14	kharkiv	13
-- 15	Kiev	13
-- 16	Lvov	13
-- 17	lviv	12
-- 18	Dnepr	10


-- Перевірка 4в. Унікальні значення решти текстових колонок (шукаємо різний регістр, пробіли, дивні значення).
SELECT 'customers.gender' AS col, gender AS value, COUNT(*) AS cnt FROM `yizhaporuch.customers` GROUP BY 2
UNION ALL SELECT 'customers.acquisition_channel', acquisition_channel, COUNT(*) FROM `yizhaporuch.customers` GROUP BY 2
UNION ALL SELECT 'customers.device_os', device_os, COUNT(*) FROM `yizhaporuch.customers` GROUP BY 2
UNION ALL SELECT 'orders.platform', platform, COUNT(*) FROM `yizhaporuch.orders` GROUP BY 2
UNION ALL SELECT 'orders.status', status, COUNT(*) FROM `yizhaporuch.orders` GROUP BY 2
UNION ALL SELECT 'orders.promo_code', promo_code, COUNT(*) FROM `yizhaporuch.orders` GROUP BY 2
UNION ALL SELECT 'orders.cancel_reason', cancel_reason, COUNT(*) FROM `yizhaporuch.orders` GROUP BY 2
UNION ALL SELECT 'couriers.vehicle_type', vehicle_type, COUNT(*) FROM `yizhaporuch.couriers` GROUP BY 2
UNION ALL SELECT 'couriers.employment_type', employment_type, COUNT(*) FROM `yizhaporuch.couriers` GROUP BY 2
UNION ALL SELECT 'restaurants.cuisine', cuisine, COUNT(*) FROM `yizhaporuch.restaurants` GROUP BY 2
UNION ALL SELECT 'weather_daily.condition', condition, COUNT(*) FROM `yizhaporuch.weather_daily` GROUP BY 2
ORDER BY col, cnt DESC;

-- Результат: брудних написань немає в gender, acquisition_channel, device_os, platform, status,
-- promo_code (4 коди), cancel_reason (4 причини), cuisine (9), condition (4), employment_type (2).
-- Знайдено: couriers.vehicle_type має 4 NULL (з 375). cancel_reason = courier_not_found у 344 замовленнях.
-- Примітка: customers.device_os пишеться iOS/Android/Web, а orders.platform ios/android/web,
-- тому при порівнянні використовувати LOWER().

-- Row	col	value	cnt
-- 1	couriers.employment_type	full-time	189
-- 2	couriers.employment_type	part-time	186
-- 3	couriers.vehicle_type	bike	148
-- 4	couriers.vehicle_type	scooter	143
-- 5	couriers.vehicle_type	car	80
-- 6	couriers.vehicle_type	null	4
-- 7	customers.acquisition_channel	organic	2114
-- 8	customers.acquisition_channel	google_ads	1537
-- 9	customers.acquisition_channel	instagram	1523
-- 10	customers.acquisition_channel	tiktok	973
-- 11	customers.acquisition_channel	referral	878
-- 12	customers.device_os	Android	3171
-- 13	customers.device_os	iOS	2920
-- 14	customers.device_os	Web	934
-- 15	customers.gender	F	3475
-- 16	customers.gender	M	2987
-- 17	customers.gender	null	563
-- 18	orders.cancel_reason	null	52829
-- 19	orders.cancel_reason	customer_changed_mind	923
-- 20	orders.cancel_reason	long_wait	653
-- 21	orders.cancel_reason	courier_not_found	344
-- 22	orders.cancel_reason	restaurant_closed	329
-- 23	orders.platform	android	25027
-- 24	orders.platform	ios	21807
-- 25	orders.platform	web	8244
-- 26	orders.promo_code	null	44091
-- 27	orders.promo_code	WELCOME20	3639
-- 28	orders.promo_code	FREEDEL	3453
-- 29	orders.promo_code	FRIDAY15	2474
-- 30	orders.promo_code	SUMMER10	1421
-- 31	orders.status	delivered	52829
-- 32	orders.status	cancelled	2249
-- 33	restaurants.cuisine	Pizza	43
-- 34	restaurants.cuisine	Sushi	33
-- 35	restaurants.cuisine	Asian	23
-- 36	restaurants.cuisine	Ukrainian	20
-- 37	restaurants.cuisine	Burgers	17
-- 38	restaurants.cuisine	Desserts	15
-- 39	restaurants.cuisine	Georgian	15
-- 40	restaurants.cuisine	Healthy	13
-- 41	restaurants.cuisine	Coffee	7
-- 42	weather_daily.condition	clear	1806
-- 43	weather_daily.condition	cloudy	1001
-- 44	weather_daily.condition	rain	674
-- 45	weather_daily.condition	snow	317


-- Перевірка 5. Скільки замовлень не мають погоди (місто ресторану + дата замовлення).
SELECT COUNT(*) AS orders_without_weather
FROM `yizhaporuch.orders` o
JOIN `yizhaporuch.restaurants` r ON r.restaurant_id = o.restaurant_id
LEFT JOIN `yizhaporuch.weather_daily` w
  ON w.city = r.city AND w.date = DATE(o.order_datetime)
WHERE w.date IS NULL;


-- Результат (сира таблиця, з дублікатами): 163 замовлення без погоди.
-- Висновок: у запитах з погодою використовуємо LEFT JOIN, щоб не втратити ці замовлення;

-- Row	orders_without_weather
-- 1	163	

-- Перевірка 5б. За якими містами та датами немає погоди (топ-20 за кількістю замовлень).
SELECT r.city, DATE(o.order_datetime) AS order_date, COUNT(*) AS orders_count
FROM `yizhaporuch.orders` o
JOIN `yizhaporuch.restaurants` r ON r.restaurant_id = o.restaurant_id
LEFT JOIN `yizhaporuch.weather_daily` w
  ON w.city = r.city AND w.date = DATE(o.order_datetime)
WHERE w.date IS NULL
GROUP BY r.city, order_date
ORDER BY orders_count DESC
LIMIT 20;

-- Результат: 12 пар (місто, дата), разом 163 замовлення (найбільше: Odesa 2025-11-30 - 23, Lviv 2025-03-21 - 21).
-- Висновок: підтверджено запитом 5в: у weather_daily немає рядків за ці 12 днів; замовлення залишаємо,
-- погоду приєднуємо через LEFT JOIN.

-- Row	city	order_date	orders_count
-- Odesa	2025-11-30	23
-- Lviv	2025-03-21	21
-- Lviv	2025-03-23	17
-- Dnipro	2025-09-14	15
-- Kharkiv	2025-12-18	14
-- Lviv	2025-06-25	13
-- Lviv	2025-07-04	13
-- Kharkiv	2025-08-05	11
-- Dnipro	2025-05-31	10
-- Kharkiv	2025-01-30	10
-- Kharkiv	2025-01-09	9
-- Dnipro	2025-01-06	7	


-- Перевірка 5в. Яких днів не вистачає в weather_daily (по 5 містах, 2024-01-01 .. 2026-01-31).
-- Очікувано 762 дні x 5 міст = 3 810 рядків; у таблиці 3 798, тобто бракує 12.
SELECT c.city, d AS missing_date
FROM `yizhaporuch.cities` c
CROSS JOIN UNNEST(GENERATE_DATE_ARRAY(DATE '2024-01-01', DATE '2026-01-31')) AS d
LEFT JOIN `yizhaporuch.weather_daily` w
  ON w.city = c.city AND w.date = d
WHERE w.date IS NULL
ORDER BY c.city, d;
-- Результат: 12 відсутніх днів: Dnipro (3), Kharkiv (4), Lviv (4), Odesa (1), Kyiv повний.
-- Усі 12 збігаються з парами з перевірки 5б; причина прогалин у джерелі невідома.

-- Row	city	missing_date
-- 1	Dnipro	2025-01-06
-- 2	Dnipro	2025-05-31
-- 3	Dnipro	2025-09-14
-- 4	Kharkiv	2025-01-09
-- 5	Kharkiv	2025-01-30
-- 6	Kharkiv	2025-08-05
-- 7	Kharkiv	2025-12-18
-- 8	Lviv	2025-03-21
-- 9	Lviv	2025-03-23
-- 10	Lviv	2025-06-25
-- 11	Lviv	2025-07-04
-- 12	Odesa	2025-11-30

-- Перевірка 6. Скільки замовлень, де total_uah не дорівнює subtotal - discount + delivery_fee.
SELECT
  COUNTIF(ABS(total_uah - (subtotal_uah - discount_uah + delivery_fee_uah)) > 0.01) AS mismatch_raw,
  COUNTIF(ABS(total_uah - (subtotal_uah - ABS(discount_uah) + delivery_fee_uah)) > 0.01) AS mismatch_with_abs_discount
FROM `yizhaporuch.orders`;

-- Результат: mismatch_raw = 6, mismatch_with_abs_discount = 0.
-- Висновок: усі 6 розбіжностей пояснюються від'ємною знижкою; ABS(discount_uah) їх виправляє.

-- Row	mismatch_raw	mismatch_with_abs_discount
-- 1	6	            0	

-- 2.4. Чисті дані: CTE orders_clean (копіюється на початок усіх наступних запитів).
-- Рішення: дублікати (rn = 1), місто та комісія з restaurants, регістр оплати, ABS знижки,
-- відстань 0-50 км, час доставки 0-300 хв (NULL залишаємо для скасованих).
WITH dedup AS (
  SELECT *,
    ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY order_datetime) AS rn
  FROM `yizhaporuch.orders`
),
orders_clean AS (
  SELECT
    d.* EXCEPT (rn),
    r.city,
    r.cuisine,
    r.commission_rate,
    DATE(d.order_datetime) AS order_date,
    LOWER(TRIM(d.payment_method)) AS payment_clean,
    ABS(d.discount_uah) AS discount_clean,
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
    AND (d.delivery_time_min IS NULL OR d.delivery_time_min BETWEEN 0 AND 300)
)
SELECT
  (SELECT COUNT(*) FROM `yizhaporuch.orders`) AS rows_before,
  COUNT(*) AS rows_after
FROM orders_clean;
-- Результат:  було 55 078, стало 54 899.
-- Розбір: -140 повних дублікатів = 54 938; -39 за фільтрами (distance 0: 12, > 50: 8,
-- delivery_time < 0: 4, > 300: 15) = 54 899. Скасовані замовлення збережені (NULL у часі дозволено).

-- Row	rows_before	rows_after
-- 1	55078	    54899	


-- 2.4 customers_clean: без дублікатів, виправлені назви міст,
-- gender NULL -> 'unknown', неможливий вік (<16 або >90) -> NULL.
WITH customers_dedup AS (
  SELECT *,
    ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY signup_date) AS rn
  FROM `yizhaporuch.customers`
),
customers_clean AS (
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
  WHERE rn = 1
)
SELECT
  (SELECT COUNT(*) FROM `yizhaporuch.customers`) AS rows_before,
  COUNT(*) AS rows_after,
  COUNT(DISTINCT customer_id) AS unique_ids,
  COUNT(DISTINCT city) AS cities,
  COUNTIF(city IS NULL) AS city_unmapped,
  COUNTIF(gender = 'unknown') AS gender_unknown,
  COUNTIF(age IS NULL) AS age_null
FROM customers_clean;

-- Результат: було 7 025, стало 7 000 (unique_ids 7 000); міст 5, city_unmapped 0;
-- gender_unknown 560; age_null 386 (382 пропуски + 6 неможливих мінус ті, що були в 25 видалених дублікатах).

-- Row	rows_before	rows_after	unique_ids	cities	city_unmapped	gender_unknown	age_null
-- 1	7025	    7000	    7000	    5	    0	            560	            386	

-- 2.4 (продовження). couriers_clean: vehicle_type NULL -> 'unknown'.
WITH couriers_clean AS (
  SELECT * REPLACE (COALESCE(vehicle_type, 'unknown') AS vehicle_type)
  FROM `yizhaporuch.couriers`
)
SELECT
  COUNT(*) AS rows_after,
  COUNT(DISTINCT courier_id) AS unique_ids,
  COUNTIF(vehicle_type = 'unknown') AS vehicle_unknown
FROM couriers_clean;

-- Результат: 375 кур'єрів, unique_ids 375, vehicle_unknown 4.

-- Row	rows_after	unique_ids	vehicle_unknown
-- 1	375	        375	        4