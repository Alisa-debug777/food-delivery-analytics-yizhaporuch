-- 03_key_questions.sql
-- Відповіді на ключові питання керівництва ЇжаПоруч.
-- Джерело: VIEW yizhaporuch.orders_clean (очищені дані, див. 04_views_for_tableau.sql).
-- Метрики за домовленістю: GMV = SUM(total_uah) для delivered; AOV = GMV / delivered;
-- частка скасувань = cancelled / усі замовлення.

-- ============================================================
-- КП1. Як змінювалися замовлення, виручка і середній чек у 2024-2025? Чи є сезонність?
-- ============================================================

-- КП1а. KPI по роках та зміна 2025 до 2024, %.
WITH y AS (
  SELECT
    EXTRACT(YEAR FROM order_date) AS year,
    COUNT(*) AS all_orders,
    COUNTIF(status = 'delivered') AS delivered_orders,
    ROUND(AVG(IF(status = 'cancelled', 1, 0)), 4) AS cancel_rate,
    ROUND(SUM(IF(status = 'delivered', total_uah, 0)), 0) AS gmv,
    ROUND(SAFE_DIVIDE(SUM(IF(status = 'delivered', total_uah, 0)),
                      COUNTIF(status = 'delivered')), 2) AS aov,
    ROUND(SUM(platform_revenue), 0) AS platform_revenue,
    COUNT(DISTINCT customer_id) AS active_customers
  FROM `yizhaporuch.orders_clean`
  GROUP BY year
)
SELECT
  *,
  ROUND(100 * SAFE_DIVIDE(delivered_orders - LAG(delivered_orders) OVER (ORDER BY year),
                          LAG(delivered_orders) OVER (ORDER BY year)), 1) AS orders_growth_pct,
  ROUND(100 * SAFE_DIVIDE(gmv - LAG(gmv) OVER (ORDER BY year),
                          LAG(gmv) OVER (ORDER BY year)), 1) AS gmv_growth_pct,
  ROUND(100 * SAFE_DIVIDE(aov - LAG(aov) OVER (ORDER BY year),
                          LAG(aov) OVER (ORDER BY year)), 1) AS aov_growth_pct,
  ROUND(100 * SAFE_DIVIDE(platform_revenue - LAG(platform_revenue) OVER (ORDER BY year),
                          LAG(platform_revenue) OVER (ORDER BY year)), 1) AS revenue_growth_pct
FROM y
ORDER BY year;

-- Результат: 2024 -> 2025: доставлені 20 172 -> 32 483 (+61,0%); GMV 12,11 -> 19,48 млн грн (+60,8%);
-- AOV 600,49 -> 599,71 (-0,1%); дохід сервісу 2,56 -> 4,12 млн грн (+61,0%);
-- активні клієнти 3 227 -> 4 538 (+40,6%); частка скасувань 4,38% -> 3,90%.

-- Row	year	all_orders	delivered_orders	cancel_rate	gmv	        aov	    platform_revenue	active_customers	orders_growth_pct	gmv_growth_pct	aov_growth_pct	revenue_growth_pct
-- 1	2024	21096	    20172	            0.0438	    12113085.0	600.49	2562813.0	        3227	            null	            null	        null	        null
-- 2	2025	33803	    32483	            0.039	    19480462.0	599.71	4124851.0	        4538	            61.0	            60.8	        -0.1	        61.0	

-- КП1б. Динаміка по місяцях: замовлення, GMV, AOV, зміна до попереднього місяця і до того самого місяця минулого року.
WITH m AS (
  SELECT
    DATE_TRUNC(order_date, MONTH) AS month,
    COUNTIF(status = 'delivered') AS delivered_orders,
    ROUND(SUM(IF(status = 'delivered', total_uah, 0)), 0) AS gmv,
    ROUND(SAFE_DIVIDE(SUM(IF(status = 'delivered', total_uah, 0)),
                      COUNTIF(status = 'delivered')), 2) AS aov
  FROM `yizhaporuch.orders_clean`
  GROUP BY month
)
SELECT
  month,
  delivered_orders,
  gmv,
  aov,
  ROUND(100 * SAFE_DIVIDE(gmv - LAG(gmv) OVER (ORDER BY month),
                          LAG(gmv) OVER (ORDER BY month)), 1) AS gmv_mom_pct,
  ROUND(100 * SAFE_DIVIDE(gmv - LAG(gmv, 12) OVER (ORDER BY month),
                          LAG(gmv, 12) OVER (ORDER BY month)), 1) AS gmv_yoy_pct
FROM m
ORDER BY month;

-- Результат: мінімум 2025 - липень (2 181), пік - грудень (3 882); у 2024 теж пік у грудні (2 737).
-- GMV yoy сповільнюється: +124% (січень 2025) -> +42,5% (грудень 2025). AOV по місяцях 585-624 грн.

-- Row	month delivered_orders	gmv	aov	gmv_mom_pct	gmv_yoy_pct
-- 1	2024-01-01	1209	722870.0	597.91	null	null
-- 2	2024-02-01	1287	762744.0	592.65	5.5	null
-- 3	2024-03-01	1408	835964.0	593.72	9.6	null
-- 4	2024-04-01	1423	863612.0	606.9	3.3	null
-- 5	2024-05-01	1487	908296.0	610.82	5.2	null
-- 6	2024-06-01	1379	860943.0	624.32	-5.2	null
-- 7	2024-07-01	1393	818714.0	587.73	-4.9	null
-- 8	2024-08-01	1593	964382.0	605.39	17.8	null
-- 9	2024-09-01	1766	1038735.0	588.19	7.7	null
-- 10	2024-10-01	2177	1271594.0	584.1	22.4	null
-- 11	2024-11-01	2313	1424123.0	615.7	12.0	null
-- 12	2024-12-01	2737	1641108.0	599.6	15.2	null
-- 13	2025-01-01	2702	1620174.0	599.62	-1.3	124.1
-- 14	2025-02-01	2457	1497278.0	609.39	-7.6	96.3
-- 15	2025-03-01	2624	1601279.0	610.24	6.9	91.5
-- 16	2025-04-01	2356	1421181.0	603.22	-11.2	64.6
-- 17	2025-05-01	2442	1440517.0	589.89	1.4	58.6
-- 18	2025-06-01	2240	1333006.0	595.09	-7.5	54.8
-- 19	2025-07-01	2181	1275594.0	584.87	-4.3	55.8
-- 20	2025-08-01	2485	1482507.0	596.58	16.2	53.7
-- 21	2025-09-01	2669	1570652.0	588.48	5.9	51.2
-- 22	2025-10-01	3078	1864852.0	605.86	18.7	46.7
-- 23	2025-11-01	3367	2034062.0	604.12	9.1	42.8
-- 24	2025-12-01	3882	2339360.0	602.62	15.0	42.5	

-- Відповідь КП1: у 2025 році замовлення і GMV зросли на ~61% (32,5 тис. доставлених замовлень, 19,5 млн грн)
-- при незмінному середньому чеку ~600 грн, тобто зростання дає лише кількість замовлень;
-- сезонність є: літній спад (червень-липень) і пік у грудні, а темпи зростання сповільнюються (+124% -> +42,5% yoy).


-- ============================================================
-- КП2. Які міста, кухні та ресторани приносять сервісу найбільше грошей?
-- ============================================================

-- КП2а. Міста: GMV, дохід сервісу, частка доходу і ресторанів, замовлень на 1 000 жителів.
WITH city_stats AS (
  SELECT
    city,
    COUNTIF(status = 'delivered') AS delivered_orders,
    ROUND(SUM(IF(status = 'delivered', total_uah, 0)), 0) AS gmv,
    ROUND(SUM(platform_revenue), 0) AS platform_revenue,
    ROUND(SAFE_DIVIDE(SUM(IF(status = 'delivered', total_uah, 0)),
                      COUNTIF(status = 'delivered')), 2) AS aov
  FROM `yizhaporuch.orders_clean`
  GROUP BY city
),
rest AS (
  SELECT city, COUNT(*) AS restaurants
  FROM `yizhaporuch.restaurants`
  GROUP BY city
)
SELECT
  s.city,
  s.delivered_orders,
  s.gmv,
  s.platform_revenue,
  s.aov,
  ROUND(100 * s.platform_revenue / SUM(s.platform_revenue) OVER (), 1) AS revenue_share_pct,
  r.restaurants,
  ROUND(100 * r.restaurants / SUM(r.restaurants) OVER (), 1) AS restaurants_share_pct,
  ci.population_k,
  ROUND(s.delivered_orders / ci.population_k, 1) AS orders_per_1000_people
FROM city_stats s
JOIN rest r ON r.city = s.city
JOIN `yizhaporuch.cities` ci ON ci.city = s.city
ORDER BY s.platform_revenue DESC;

-- Результат: 5 міст. Дохід сервісу / частка ресторанів: Київ 2,73 млн (40,9% / 37,6%), Львів 1,17 млн (17,4% / 18,3%),
-- Одеса 1,05 млн (15,7% / 16,1%), Харків 0,89 млн (13,3% / 14,0%), Дніпро 0,85 млн (12,7% / 14,0%).
-- AOV: Дніпро 656, Харків 625, Одеса 612, Київ 588, Львів 562 грн.
-- Замовлень на 1 000 жителів (за 2 роки): Львів 13,5, Одеса 7,9, Київ 7,3, Дніпро 6,5, Харків 5,1.
-- Контроль: сума доставлених по містах 52 655 = 20 172 + 32 483 з КП1а.

-- Row	city	delivered_orders	gmv	         platform_revenue	aov	    revenue_share_pct	restaurants	restaurants_share_pct	population_k	orders_per_1000_people
-- 1	Kyiv	21655	            12742138.0	 2734541.0	        588.42	40.9	             70	        37.6	                2950     	    7.3
-- 2	Lviv	9725	            5463625.0	 1165077.0	        561.81	17.4                 34	        18.3	                720	            13.5
-- 3	Odesa	7947	            4861244.0	 1046849.0	        611.71  15.7	             30	        16.1	                1010	        7.9
-- 4	Kharkiv	7100	            4440117.0	 892263.0	        625.37	13.3	             26	        14.0	                1400	        5.1
-- 5	Dnipro	6228	            4086423.0	 848935.0	        656.14	12.7	             26	        14.0	                960	            6.5	

-- КП2б. Кухні з понад 1 000 доставлених замовлень: GMV, дохід сервісу, AOV.
SELECT
  cuisine,
  COUNTIF(status = 'delivered') AS delivered_orders,
  ROUND(SUM(IF(status = 'delivered', total_uah, 0)), 0) AS gmv,
  ROUND(SUM(platform_revenue), 0) AS platform_revenue,
  ROUND(SAFE_DIVIDE(SUM(IF(status = 'delivered', total_uah, 0)),
                    COUNTIF(status = 'delivered')), 2) AS aov
FROM `yizhaporuch.orders_clean`
GROUP BY cuisine
HAVING COUNTIF(status = 'delivered') > 1000
ORDER BY platform_revenue DESC;

-- Результат: 9 кухонь, усі мають понад 1 000 доставлених (HAVING нікого не відсікає, найменша Coffee - 1 475).
-- Дохід сервісу: Pizza 1,503 млн, Sushi 1,502 млн, Asian 0,78, Burgers 0,71, Ukrainian 0,70, Healthy 0,52, Georgian 0,44, Desserts 0,42, Coffee 0,12.
-- За GMV перші суші (7,68 млн), за кількістю замовлень піца (11 913). AOV: суші 807 грн, піца 609, Coffee 315.
-- Піца й суші разом дають ~45% доходу сервісу.

-- Row	cuisine	    delivered_orders	gmv	        platform_revenue	aov
-- 1	Pizza	    11913	            7259661.0	1503062.0	        609.39
-- 2	Sushi	    9514	            7676211.0	1501637.0	        806.83
-- 3	Asian	    6417	            3467710.0	780559.0	        540.39
-- 4	Burgers	    5622	            3336002.0	708807.0	        593.38
-- 5	Ukrainian	6256	            3166635.0	703537.0	        506.18
-- 6	Healthy	    3356	            2352002.0	516346.0	        700.83
-- 7	Georgian	3916	            2037270.0	435060.0	        520.24
-- 8	Desserts	4186	            1833826.0	416676.0	        438.09
-- 9	Coffee	    1475	            464230.0	121979.0	        314.73	

-- КП2в. Топ-3 ресторани за GMV у кожному місті за 2025 рік.
WITH rest_gmv AS (
  SELECT
    o.city,
    o.restaurant_id,
    r.restaurant_name,
    o.cuisine,
    ROUND(SUM(IF(o.status = 'delivered', o.total_uah, 0)), 0) AS gmv
  FROM `yizhaporuch.orders_clean` o
  JOIN `yizhaporuch.restaurants` r ON r.restaurant_id = o.restaurant_id
  WHERE EXTRACT(YEAR FROM o.order_date) = 2025
  GROUP BY o.city, o.restaurant_id, r.restaurant_name, o.cuisine
),
ranked AS (
  SELECT *, RANK() OVER (PARTITION BY city ORDER BY gmv DESC) AS rnk
  FROM rest_gmv
)
SELECT city, rnk, restaurant_name, cuisine, gmv
FROM ranked
WHERE rnk <= 3
ORDER BY city, rnk;

-- Результат (2025): №1 у містах: Dnipro - Little Maki (Sushi, 426 тис. грн), Kharkiv - Happy Maki (Sushi, 256 тис.),
-- Kyiv - Big Patty (Burgers, 425 тис.), Lviv - Fresh Patty (Burgers, 278 тис.), Odesa - Lucky Pizzeria (Pizza, 262 тис.).
-- Найбільший ресторан сервісу за GMV 2025 - Little Maki у Дніпрі, трохи випереджає Big Patty з Києва.

-- Row	city	rnk	restaurant_name	cuisine	    gmv
-- 1	Dnipro	1	Little Maki	    Sushi	    426252.0
-- 2	Dnipro	2	Lucky Salad	    Healthy	    322855.0
-- 3	Dnipro	3	Little Roll	    Sushi	    214584.0
-- 4	Kharkiv	1	Happy Maki	    Sushi	    256482.0
-- 5	Kharkiv	2	Golden Pizza	Pizza	    241396.0
-- 6	Kharkiv	3	Royal Sushi	    Sushi	    193475.0
-- 7	Kyiv	1	Big Patty	    Burgers	    424583.0
-- 8	Kyiv	2	Green Noodle	Asian	    359852.0
-- 9	Kyiv	3	Royal Roll	    Sushi	    349580.0
-- 10	Lviv	1	Fresh Patty     Burgers	    277945.0
-- 11	Lviv	2	Golden Khata	Ukrainian	236620.0
-- 12	Lviv	3	Golden Pizzeria	Pizza	    184495.0
-- 13	Odesa	1	Lucky Pizzeria	Pizza	    262171.0
-- 14	Odesa	2	Urban Slice	    Pizza	    198345.0
-- 15	Odesa	3	Sunny Donut	    Desserts	183643.0	

-- КП2г. Правило Парето: скільки ресторанів дають 80% GMV.
WITH g AS (
  SELECT restaurant_id, SUM(IF(status = 'delivered', total_uah, 0)) AS gmv
  FROM `yizhaporuch.orders_clean`
  GROUP BY restaurant_id
),
c AS (
  SELECT
    restaurant_id,
    gmv,
    SUM(gmv) OVER (ORDER BY gmv DESC ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS cum_gmv,
    SUM(gmv) OVER () AS total_gmv
  FROM g
)
SELECT
  COUNTIF(cum_gmv - gmv < 0.8 * total_gmv) AS restaurants_for_80pct,
  COUNT(*) AS all_restaurants
FROM c;

-- Результат: 103 з 186 ресторанів (55%) дають 80% GMV.
-- Висновок: правило Парето (80/20) не виконується, залежності від кількох ресторанів немає.

-- Row	restaurants_for_80pct	all_restaurants
-- 1	103	                    186

-- Відповідь КП2: Київ дає 40,9% доходу сервісу (2,73 млн грн) при 37,6% ресторанів, піца й суші разом приносять ~45% доходу
-- (по 1,5 млн грн), а 80% GMV дають 103 з 186 ресторанів, тобто виручка не залежить від кількох закладів.


-- ============================================================
-- КП3. Що впливає на час доставки і частку запізнень: погода, транспорт, година, відстань, досвід кур'єра?
-- ============================================================

-- КП3а. Погода x транспорт кур'єра: середній час доставки і частка запізнень.
-- Контроль JOIN: сума delivered_orders має бути 52 655 (без задвоєнь і втрат).
SELECT
  COALESCE(w.condition, 'no_data') AS weather,
  cr.vehicle_type,
  COUNT(*) AS delivered_orders,
  ROUND(AVG(o.delivery_time_min), 1) AS avg_delivery_min,
  ROUND(100 * AVG(o.is_late), 1) AS late_pct
FROM `yizhaporuch.orders_clean` o
LEFT JOIN `yizhaporuch.weather_daily` w ON w.city = o.city AND w.date = o.order_date
LEFT JOIN `yizhaporuch.couriers_clean` cr ON cr.courier_id = o.courier_id
WHERE o.status = 'delivered'
GROUP BY weather, cr.vehicle_type
ORDER BY weather, cr.vehicle_type;

-- Результат: контроль 52 655 доставлених (clear 25 104, cloudy 13 950, rain 9 000, snow 4 445, no_data 156).
-- Велосипедисти: ясно 39,3 хв / 34,9% запізнень; дощ 44,1 / 56,0%; сніг 48,7 / 71,8% (+9,4 хв і +36,9 п.п. до ясної погоди).
-- Авто: ясно 35,6 / 21,2%; сніг 38,8 / 35,0%. Самокати: ясно 34,1 / 16,3%; сніг 38,3 / 30,5%.
-- Ясна і хмарна погода майже однакові. 4 кур'єри з vehicle_type unknown поводяться як велосипедисти (мала вибірка).

-- Row	weather	vehicle_type	delivered_orders	avg_delivery_min	late_pct
-- 1	clear	bike	        9956	            39.3	            34.9
-- 2	clear	car	            5517	            35.6	            21.2
-- 3	clear	scooter	        9371	            34.1	            16.3
-- 4	clear	unknown	        260	                40.1	            36.2
-- 5	cloudy	bike	        5446	            39.2	            34.1
-- 6	cloudy	car	            3075	            35.4	            21.5
-- 7	cloudy	scooter	        5298	            34.2	            17.1
-- 8	cloudy	unknown	        131	                40.7	            41.2
-- 9	no_data	bike	        65	                39.1	            30.8
-- 10	no_data	car	            49	                34.9	            8.2
-- 11	no_data	scooter	        42	                34.2	            21.4
-- 12	rain	bike	        3554	            44.1	            56.0
-- 13	rain	car	            1968	            36.5	            24.7
-- 14	rain	scooter	        3380	            35.8	            22.1
-- 15	rain	unknown	        98	                45.6	            56.1
-- 16	snow	bike	        1747	            48.7	            71.8
-- 17	snow	car	            923	                38.8	            35.0
-- 18	snow	scooter	        1716	            38.3	            30.5
-- 19	snow	unknown	        59	                44.7	            67.8	

-- КП3б. За годиною замовлення.
SELECT
  EXTRACT(HOUR FROM order_datetime) AS hour,
  COUNT(*) AS delivered_orders,
  ROUND(AVG(delivery_time_min), 1) AS avg_delivery_min,
  ROUND(100 * AVG(is_late), 1) AS late_pct
FROM `yizhaporuch.orders_clean`
WHERE status = 'delivered'
GROUP BY hour
ORDER BY hour;

-- Результат: у години пік 12-13 і 18-20 (≈48,5% доставлених: 25 556 з 52 655) середній час ≈40 хв і запізнень ≈38-39%;
-- в інші години ≈35 хв і ≈19-20% (о 14:00 вже 19,8%). Ранок 5-6 год трохи вище на малих вибірках.

-- Row	hour  delivered_orders	avg_delivery_min	late_pct
-- 1	0	  422	            34.8	            19.0
-- 2	1	  197	            35.5	            17.8
-- 3	2	  105	            35.5	            21.9
-- 4	3	  31	            34.5	            16.1
-- 5	4	  58	            33.0	            10.3
-- 6	5	  61	            35.9	            24.6
-- 7	6	  185	            36.3	            25.9
-- 8	7	  597	            35.1	            18.4
-- 9	8	  1254	            35.0	            18.3
-- 10	9	  1579	            35.1	            20.5
-- 11	10	  2029	            34.3	            18.0
-- 12	11	  3116	            35.3	            20.0
-- 13	12	  4953	            40.5	            39.3
-- 14	13	  4737	            40.2	            38.8
-- 15	14	  2973	            34.7	            19.8
-- 16	15	  2157	            35.2	            20.0
-- 17	16	  2380	            34.8	            19.2
-- 18	17	  3356	            34.7	            19.0
-- 19	18	  4911	            40.2	            38.3
-- 20	19	  5850	            40.3	            38.2
-- 21	20	  5105	            40.4	            39.1
-- 22	21	  3598	            34.8	            19.6
-- 23	22	  1981	            34.8	            20.7
-- 24	23	  1020	            35.2	            19.6	

-- КП3в. За групами відстані.
SELECT
  CASE
    WHEN distance_km < 2 THEN '1) 0-2 км'
    WHEN distance_km < 4 THEN '2) 2-4 км'
    WHEN distance_km < 6 THEN '3) 4-6 км'
    ELSE '4) 6+ км'
  END AS distance_group,
  COUNT(*) AS delivered_orders,
  ROUND(AVG(delivery_time_min), 1) AS avg_delivery_min,
  ROUND(100 * AVG(is_late), 1) AS late_pct
FROM `yizhaporuch.orders_clean`
WHERE status = 'delivered'
GROUP BY distance_group
ORDER BY distance_group;

-- Результат: середній час зростає з відстанню: 0-2 км 31,0 хв; 2-4 км 35,7; 4-6 км 42,3; 6+ км 53,8.
-- Частка запізнень майже не росте до 6 км (28,9% / 27,3% / 29,7%) і стрибає на 6+ км (36,1%).
-- Контроль: 10 909 + 26 900 + 10 445 + 4 401 = 52 655 доставлених.

-- Row	distance_group	delivered_orders	avg_delivery_min	late_pct
-- 1	1) 0-2 км	    10909	            31.0	            28.9
-- 2	2) 2-4 км	    26900	            35.7	            27.3
-- 3	3) 4-6 км	    10445	            42.3	            29.7
-- 4	4) 6+ км	    4401	            53.8	            36.1	

-- КП3г. За досвідом кур'єра (днів від найму до дати замовлення).
-- Група 0) покаже замовлення, зроблені до дати найму кур'єра (ймовірна помилка даних).
SELECT
  CASE
    WHEN DATE_DIFF(o.order_date, cr.hire_date, DAY) < 0 THEN '0) до найму (помилка?)'
    WHEN DATE_DIFF(o.order_date, cr.hire_date, DAY) < 60 THEN '1) до 60 днів'
    WHEN DATE_DIFF(o.order_date, cr.hire_date, DAY) <= 180 THEN '2) 60-180 днів'
    ELSE '3) понад 180 днів'
  END AS experience_group,
  COUNT(*) AS delivered_orders,
  ROUND(AVG(o.delivery_time_min), 1) AS avg_delivery_min,
  ROUND(100 * AVG(o.is_late), 1) AS late_pct
FROM `yizhaporuch.orders_clean` o
JOIN `yizhaporuch.couriers_clean` cr ON cr.courier_id = o.courier_id
WHERE o.status = 'delivered'
GROUP BY experience_group
ORDER BY experience_group;

-- Результат: чим менший досвід кур'єра, тим повільніше і частіше запізнення:
-- до 60 днів 41,6 хв / 45,7%; 60-180 днів 38,5 / 32,2%; понад 180 днів 36,6 / 25,3%.
-- Групи "до найму" немає (замовлень до дати найму кур'єра не знайдено). Контроль: 52 655.

-- Row	experience_group	delivered_orders	avg_delivery_min	late_pct
-- 1	1) до 60 днів	    5366	            41.6	            45.7
-- 2	2) 60-180 днів	    1413	            38.5	            32.2
-- 3	3) понад 180 днів	35876	            36.6	            25.3	

-- Відповідь КП3: сильніше за все час і запізнення збільшують: сніг для велокур'єрів (48,7 хв і 71,8% запізнень проти 39,3 хв і 34,9% у ясну погоду),
-- пікові години 12-13 і 18-20 (~40 хв і ~39% проти ~35 хв і ~20%) і малий досвід кур'єра (до 60 днів: 45,7% запізнень проти 25,3% понад 180 днів);
-- відстань подовжує доставку з 31 до 54 хв, але частка запізнень помітно зростає лише на 6+ км (36,1%).


-- ============================================================
-- КП4. Як запізнення і погода пов'язані з оцінками клієнтів і скасуваннями?
-- ============================================================
-- Увага: оцінку ставлять не всі (приблизно 43% доставлених), тож середні рахуємо лише по замовленнях з оцінкою.

-- КП4а. Середня оцінка: вчасно проти із запізненням.
SELECT
  IF(is_late = 1, 'late', 'on_time') AS delivery,
  COUNT(*) AS delivered_orders,
  COUNT(customer_rating) AS rated_orders,
  ROUND(AVG(customer_rating), 2) AS avg_rating
FROM `yizhaporuch.orders_clean`
WHERE status = 'delivered'
GROUP BY delivery
ORDER BY delivery;

-- Результат: із запізненням 15 199 замовлень (28,9% доставлених), оцінка 3,35 (оцінили 6 735);
-- вчасно 37 456, оцінка 4,51 (оцінили 16 803). Контроль: 52 655. Оцінку ставлять 44,7% (23 538).

-- Row	delivery	delivered_orders	rated_orders	avg_rating
-- 1	late	    15199	            6735	        3.35
-- 2	on_time	    37456	            16803	        4.51	

-- КП4б. Середня оцінка за розміром запізнення.
SELECT
  CASE
    WHEN delivery_time_min <= promised_time_min THEN '1) вчасно'
    WHEN delivery_time_min - promised_time_min <= 10 THEN '2) до 10 хв'
    WHEN delivery_time_min - promised_time_min <= 20 THEN '3) 10-20 хв'
    ELSE '4) понад 20 хв'
  END AS delay_group,
  COUNT(*) AS delivered_orders,
  COUNT(customer_rating) AS rated_orders,
  ROUND(AVG(customer_rating), 2) AS avg_rating
FROM `yizhaporuch.orders_clean`
WHERE status = 'delivered'
GROUP BY delay_group
ORDER BY delay_group;

-- Результат: вчасно 4,51; до 10 хв 3,45; 10-20 хв 3,07; понад 20 хв 2,56 (кількість доставлених 37 456 / 11 915 / 2 763 / 521).
-- Навіть запізнення до 10 хв знижує оцінку на 1,06 бала.

-- Row	delay_group	delivered_orders	rated_orders	avg_rating
-- 1	1) вчасно	37456	16803	4.51
-- 2	2) до 10 хв	11915	5315	3.45
-- 3	3) 10-20 хв	2763	1208	3.07
-- 4	4) понад 20 хв	521	212	2.56	

-- КП4в. Частка скасувань за погодою (контроль: сума all_orders = 54 899).
SELECT
  COALESCE(w.condition, 'no_data') AS weather,
  COUNT(*) AS all_orders,
  COUNTIF(o.status = 'cancelled') AS cancelled,
  ROUND(100 * AVG(IF(o.status = 'cancelled', 1, 0)), 2) AS cancel_pct
FROM `yizhaporuch.orders_clean` o
LEFT JOIN `yizhaporuch.weather_daily` w ON w.city = o.city AND w.date = o.order_date
GROUP BY weather
ORDER BY weather;

-- Результат: частка скасувань: clear 3,96%, cloudy 3,55%, rain 4,04%, snow 6,50% (309 з 4 754), no_data 4,29% (163 замовлення, мало).
-- Контроль: сума замовлень 54 899, скасованих 2 244. Сніг підвищує скасування у 1,6 раза, дощ майже не впливає.

-- Row	weather	all_orders	cancelled	cancel_pct
-- 1	clear	26140	1036	3.96
-- 2	cloudy	14463	513	3.55
-- 3	no_data	163	7	4.29
-- 4	rain	9379	379	4.04
-- 5	snow	4754	309	6.5	

-- КП4г. Причини скасування: кількість і частка.
SELECT
  cancel_reason,
  COUNT(*) AS cancelled_orders,
  ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS share_pct
FROM `yizhaporuch.orders_clean`
WHERE status = 'cancelled'
GROUP BY cancel_reason
ORDER BY cancelled_orders DESC;

-- Результат: customer_changed_mind 918 (40,9%), long_wait 653 (29,1%), courier_not_found 344 (15,3%), restaurant_closed 329 (14,7%).
-- Контроль: 2 244 скасованих. long_wait + courier_not_found = 44,4%.

-- Row	cancel_reason	cancelled_orders	share_pct
-- 1	customer_changed_mind	918	40.9
-- 2	long_wait	653	29.1
-- 3	courier_not_found	344	15.3
-- 4	restaurant_closed	329	14.7	

-- Відповідь КП4: запізнення сильно знижують оцінки (4,51 вчасно проти 3,35 із запізненням, 2,56 при запізненні понад 20 хв),
-- а сніг підвищує частку скасувань до 6,5% проти 3,96% у ясну погоду (дощ майже не змінює: 4,04%);
-- 44,4% скасувань пов'язані з кур'єром або очікуванням (courier_not_found 15,3% + long_wait 29,1%).


-- ============================================================
-- КП5. Які канали залучення приводять найцінніших клієнтів і скільки коштує один клієнт?
-- ============================================================

-- КП5а. По каналах: клієнти, замовлення, GMV і дохід на клієнта; CAC; відношення доходу до CAC.
-- CAC = витрати каналу 2024-2025 / кількість клієнтів каналу, що зареєструвались у 2024-2025.
-- Дохід на нового клієнта рахуємо для тієї ж когорти (signup_date >= 2024-01-01), щоб порівняння з CAC було чесним.
-- organic: витрат немає, CAC порожній.
WITH ord AS (
  SELECT
    customer_id,
    COUNTIF(status = 'delivered') AS delivered_orders,
    SUM(IF(status = 'delivered', total_uah, 0)) AS gmv,
    SUM(platform_revenue) AS platform_revenue
  FROM `yizhaporuch.orders_clean`
  GROUP BY customer_id
),
per_customer AS (
  SELECT
    c.acquisition_channel,
    c.signup_date,
    COALESCE(o.delivered_orders, 0) AS delivered_orders,
    COALESCE(o.gmv, 0) AS gmv,
    COALESCE(o.platform_revenue, 0) AS platform_revenue
  FROM `yizhaporuch.customers_clean` c
  LEFT JOIN ord o ON o.customer_id = c.customer_id
),
channel_stats AS (
  SELECT
    acquisition_channel,
    COUNT(*) AS customers,
    ROUND(AVG(delivered_orders), 1) AS orders_per_customer,
    ROUND(AVG(gmv), 0) AS gmv_per_customer,
    ROUND(AVG(platform_revenue), 0) AS revenue_per_customer,
    COUNTIF(signup_date >= '2024-01-01') AS new_customers_2024_25,
    ROUND(AVG(IF(signup_date >= '2024-01-01', platform_revenue, NULL)), 0) AS revenue_per_new_customer
  FROM per_customer
  GROUP BY acquisition_channel
),
spend AS (
  SELECT channel, SUM(spend_uah) AS total_spend
  FROM `yizhaporuch.marketing_spend`
  GROUP BY channel
)
SELECT
  s.acquisition_channel,
  s.customers,
  s.orders_per_customer,
  s.gmv_per_customer,
  s.revenue_per_customer,
  s.new_customers_2024_25,
  sp.total_spend,
  ROUND(SAFE_DIVIDE(sp.total_spend, s.new_customers_2024_25), 0) AS cac,
  s.revenue_per_new_customer,
  ROUND(SAFE_DIVIDE(s.revenue_per_new_customer,
                    SAFE_DIVIDE(sp.total_spend, s.new_customers_2024_25)), 2) AS revenue_to_cac
FROM channel_stats s
LEFT JOIN spend sp ON sp.channel = s.acquisition_channel
ORDER BY revenue_to_cac DESC;

-- Результат: контроль 7 000 клієнтів. CAC / дохід сервісу на нового клієнта / окупність:
-- referral 100 / 1 551 / 15,5x (12,7 замовлень на клієнта); google_ads 403 / 974 / 2,4x; instagram 366 / 649 / 1,8x;
-- tiktok 414 / 365 / 0,88x (2,9 замовлень на клієнта); organic без витрат, 1 093 грн на нового клієнта.

-- Row	acquisition_channel	customers	orders_per_customer	gmv_per_customer	revenue_per_customer	new_customers_2024_25	total_spend	 cac	revenue_per_new_customer	revenue_to_cac
-- 1	referral	        875	        12.7	            7581.0	            1590.0	                733	                    73300.0	     100.0	1551.0	                    15.51
-- 2	google_ads	        1529	    7.5	                4499.0	            958.0	                1306	                526250.0	 403.0	974.0	                    2.42
-- 3	instagram	        1519	    5.3	                3207.0	            666.0	                1271	                464930.0	 366.0	649.0	                    1.77
-- 4	tiktok	            969	        2.9	                1732.0	            348.0	                810	                    335150.0	 414.0	365.0	                    0.88
-- 5	organic	            2108	    9.1	                5471.0	            1178.0	                1781	                null	     null	1093.0	                    null	

-- Відповідь КП5: найцінніший канал - referral (CAC 100 грн, дохід сервісу 1 551 грн на клієнта, окупність 15,5x);
-- найменш ефективний - TikTok: клієнт коштує 414 грн, а приносить 365 грн доходу сервісу (0,88x), тобто канал не окупається.


-- КП5б. Перевірка: чи не пояснюється низька окупність каналу віком клієнтів
-- (скільки днів у середньому минуло від реєстрації до 2025-12-31 для нових клієнтів кожного каналу).
SELECT
  acquisition_channel,
  COUNT(*) AS new_customers_2024_25,
  ROUND(AVG(DATE_DIFF(DATE '2025-12-31', signup_date, DAY)), 0) AS avg_days_since_signup
FROM `yizhaporuch.customers_clean`
WHERE signup_date >= '2024-01-01'
GROUP BY acquisition_channel
ORDER BY avg_days_since_signup;

-- Результат: середній вік нових клієнтів до 2025-12-31: organic 348 днів, instagram 348, tiktok 351, google_ads 351, referral 358.
-- Різниця не більша за 10 днів, тож низька окупність TikTok не пояснюється віком клієнтів.

-- Row	acquisition_channel	new_customers_2024_25	avg_days_since_signup
-- 1	organic	            1781	                348.0
-- 2	instagram	        1271	                348.0
-- 3	tiktok	            810	                    351.0
-- 4	google_ads	        1306	                351.0
-- 5	referral	        733	                    358.0	


-- ============================================================
-- КП6. Чи працюють промокоди: чи збільшують вони чек і повторні замовлення?
-- ============================================================

-- КП6а. По кожному промокоду і без нього (доставлені): замовлення, середній чек, знижки, дохід сервісу.
SELECT
  COALESCE(promo_code, 'no_promo') AS promo,
  COUNT(*) AS delivered_orders,
  ROUND(AVG(subtotal_uah), 0) AS avg_subtotal,
  ROUND(AVG(total_uah), 0) AS avg_total,
  ROUND(SUM(discount_uah), 0) AS total_discount,
  ROUND(SUM(platform_revenue), 0) AS platform_revenue,
  ROUND(AVG(platform_revenue), 0) AS revenue_per_order
FROM `yizhaporuch.orders_clean`
WHERE status = 'delivered'
GROUP BY promo
ORDER BY delivered_orders DESC;

-- Результат: контроль 52 655 доставлених (42 175 без промокоду, 10 480 з промокодом = 19,9%).
-- Середня вартість їжі: no_promo 586, WELCOME20 597, FREEDEL 593, FRIDAY15 624, SUMMER10 615 грн.
-- Знижки: WELCOME20 355 840 грн (~102 грн на замовлення), FRIDAY15 220 039 (~94), SUMMER10 83 518 (~62).
-- FREEDEL: discount_uah = 0, його вартість видно лише в delivery_fee_uah, тому total_discount її занижує.
-- Дохід сервісу з замовлення: no_promo 140, FREEDEL 118, SUMMER10 85, FRIDAY15 53, WELCOME20 41 грн.
-- Замовлення з промокодом: 19,9% замовлень і ~11,5% доходу сервісу.

-- Row	promo	   delivered_orders	avg_subtotal	avg_total	total_discount	platform_revenue	revenue_per_order
-- 1	no_promo   42175	        586.0	        610.0	    0.0	            5916695.0	        140.0
-- 2	WELCOME20  3472	            597.0	        520.0	    355840.0	    143266.0	        41.0
-- 3	FREEDEL	   3298	            593.0	        593.0	    0.0	            388135.0	        118.0
-- 4	FRIDAY15   2352	            624.0	        553.0	    220039.0	    123887.0	        53.0
-- 5	SUMMER10   1358	            615.0	        578.0	    83518.0	        115680.0	        85.0	

-- КП6б. Чи збільшує FRIDAY15 чек: порівняння лише серед п'ятничних замовлень (DAYOFWEEK: 6 = п'ятниця).
SELECT
  IF(promo_code = 'FRIDAY15', 'FRIDAY15', 'other_friday_orders') AS friday_group,
  COUNT(*) AS delivered_orders,
  ROUND(AVG(subtotal_uah), 1) AS avg_subtotal
FROM `yizhaporuch.orders_clean`
WHERE status = 'delivered' AND EXTRACT(DAYOFWEEK FROM order_date) = 6
GROUP BY friday_group
ORDER BY friday_group;

-- Результат: FRIDAY15 623,7 грн (2 352 замовлень) проти 590,5 грн в інших п'ятничних (6 264): +33,2 грн (+5,6%) до вартості їжі.
-- Це спостереження, а не експеримент; значущість і ефект вибору перевіримо в Python (завдання 4.14).

-- Row	friday_group	    delivered_orders	avg_subtotal
-- 1	FRIDAY15	        2352	            623.7
-- 2	other_friday_orders	6264	            590.5	

-- КП6в. Повторні замовлення: частка клієнтів (зареєстрованих у 2024-2025), що зробили щонайменше ще одне
-- доставлене замовлення, залежно від того, чи було їхнє перше замовлення з WELCOME20.
WITH first_orders AS (
  SELECT
    o.customer_id,
    o.promo_code,
    ROW_NUMBER() OVER (PARTITION BY o.customer_id ORDER BY o.order_datetime) AS rn,
    COUNT(*) OVER (PARTITION BY o.customer_id) AS orders_total
  FROM `yizhaporuch.orders_clean` o
  JOIN `yizhaporuch.customers_clean` c ON c.customer_id = o.customer_id
  WHERE o.status = 'delivered' AND c.signup_date >= '2024-01-01'
)
SELECT
  IF(COALESCE(promo_code, '') = 'WELCOME20', 'first_order_WELCOME20', 'first_order_other') AS first_order_type,
  COUNT(*) AS customers,
  COUNTIF(orders_total > 1) AS repeat_customers,
  ROUND(100 * COUNTIF(orders_total > 1) / COUNT(*), 1) AS repeat_pct
FROM first_orders
WHERE rn = 1
GROUP BY first_order_type
ORDER BY first_order_type;

-- Результат: клієнти, зареєстровані у 2024-2025 з доставленим замовленням (5 555): перше замовлення з WELCOME20 -
-- 3 462 клієнти, 71,2% зробили ще замовлення; перше без WELCOME20 - 2 093 клієнти, 69,7%. Різниця 1,5 п.п.,
-- імовірно в межах випадкових коливань (перевіримо тестом).

-- Row	first_order_type	    customers	repeat_customers	repeat_pct
-- 1	first_order_WELCOME20	3462	    2464	            71.2
-- 2	first_order_other	    2093	    1458	            69.7	

-- Відповідь КП6: промокоди чек майже не збільшують (FRIDAY15: +5,6% до вартості їжі в п'ятницю, 624 проти 591 грн),
-- а дохід сервісу з замовлення падає з 140 грн без промокоду до 41-118 грн; повторних замовлень після WELCOME20 71,2% проти 69,7%
-- без нього (різниця 1,5 п.п.), тож за цими даними промокоди, схоже, не окупаються; остаточно перевіримо тестами в Python (4.14-4.16).


-- ============================================================
-- КП7. Чи варто запускати новий checkout для всіх користувачів (A/B-тест)?
-- ============================================================

-- КП7-0а. Перевірка якості ab_test_sessions: унікальні значення ключових колонок.
SELECT 'test_group' AS col, test_group AS value, COUNT(*) AS cnt FROM `yizhaporuch.ab_test_sessions` GROUP BY 2
UNION ALL SELECT 'device_os', device_os, COUNT(*) FROM `yizhaporuch.ab_test_sessions` GROUP BY 2
UNION ALL SELECT 'city', city, COUNT(*) FROM `yizhaporuch.ab_test_sessions` GROUP BY 2
UNION ALL SELECT 'converted', CAST(converted AS STRING), COUNT(*) FROM `yizhaporuch.ab_test_sessions` GROUP BY 2
ORDER BY col, cnt DESC;

-- Результат: 2 групи (control 15 802, treatment 16 198), 3 пристрої (Android 14 309, iOS 13 358, Web 4 333),
-- 5 міст без брудних написань, converted 0/1 (28 218 / 3 782). Брудних значень немає.

-- Row	col	        value	    cnt
-- 1	city	    Kyiv	    13127
-- 2	city	    Lviv	    5756
-- 3	city	    Odesa	    4883
-- 4	city	    Kharkiv	    4197
-- 5	city	    Dnipro	    4037
-- 6	converted	0	        28218
-- 7	converted	1   	    3782
-- 8	device_os	Android	    14309
-- 9	device_os	iOS	        13358
-- 10	device_os	Web	        4333
-- 11	test_group	treatment	16198
-- 12	test_group	control	    15802	

-- КП7-0б. Цілісність: дублікати сесій, діапазони, узгодженість converted і order_value, клієнти в обох групах.
SELECT
  COUNT(*) AS sessions,
  COUNT(DISTINCT session_id) AS unique_sessions,
  MIN(session_datetime) AS min_datetime,
  MAX(session_datetime) AS max_datetime,
  MIN(checkout_time_sec) AS min_sec,
  MAX(checkout_time_sec) AS max_sec,
  COUNTIF(checkout_time_sec IS NULL) AS sec_null,
  COUNTIF(converted = 1 AND order_value_uah IS NULL) AS converted_without_value,
  COUNTIF(converted = 0 AND order_value_uah IS NOT NULL) AS not_converted_with_value,
  MIN(order_value_uah) AS min_value,
  MAX(order_value_uah) AS max_value,
  (SELECT COUNT(*) FROM (
     SELECT customer_id FROM `yizhaporuch.ab_test_sessions`
     GROUP BY customer_id HAVING COUNT(DISTINCT test_group) > 1)) AS customers_in_both_groups
FROM `yizhaporuch.ab_test_sessions`;

-- Результат: 32 000 сесій, усі унікальні; дати 2025-10-15..2025-11-30; checkout_time_sec 9..630 без NULL;
-- converted і order_value_uah узгоджені (0 розбіжностей); order_value 94..2 421 грн.
-- Увага: 5 293 клієнти мають сесії в обох групах (розподіл по сесіях, а не по клієнтах).

-- Row	sessions	unique_sessions	min_datetime	        max_datetime	            min_sec	max_sec	sec_null	converted_without_value	not_converted_with_value	min_value	max_value	customers_in_both_groups
-- 1	32000	    32000	        2025-10-15 00:00:39 UTC	2025-11-30 23:59:52 UTC	9.0	630.0	        0	        0	                    0	                        94.0	    2421.0	    5293	

-- КП7а. По групах: сесії, конверсія, середній чек, час на checkout (медіана і середнє).
SELECT
  test_group,
  COUNT(*) AS sessions,
  SUM(converted) AS conversions,
  ROUND(100 * AVG(converted), 2) AS conversion_pct,
  ROUND(AVG(order_value_uah), 1) AS avg_order_value,
  ROUND(APPROX_QUANTILES(checkout_time_sec, 2)[OFFSET(1)], 1) AS median_checkout_sec,
  ROUND(AVG(checkout_time_sec), 1) AS avg_checkout_sec
FROM `yizhaporuch.ab_test_sessions`
GROUP BY test_group
ORDER BY test_group;

-- Результат: control 15 802 сесій, 1 770 замовлень, конверсія 11,20%, чек 576,8 грн, медіана checkout 83 с (середнє 96,3);
-- treatment 16 198 сесій, 2 012 замовлень, 12,42%, чек 569,3 грн, медіана 70 с (середнє 80,9).
-- Приріст конверсії +1,22 п.п. (+10,9% відносно); чек -7,5 грн (-1,3%); медіана checkout -13 с (-15,7%).
-- Групи за розміром близькі: control 49,4%, treatment 50,6%.

-- Row	test_group	sessions	conversions	conversion_pct	avg_order_value	median_checkout_sec	avg_checkout_sec
-- 1	control	    15802	    1770	    11.2	        576.8	        83.0	            96.3
-- 2	treatment	16198	    2012	    12.42	        569.3	        70.0	            80.9	

-- КП7б. Те саме в розрізі пристрою (device_os).
SELECT
  device_os,
  test_group,
  COUNT(*) AS sessions,
  ROUND(100 * AVG(converted), 2) AS conversion_pct,
  ROUND(AVG(order_value_uah), 1) AS avg_order_value,
  ROUND(APPROX_QUANTILES(checkout_time_sec, 2)[OFFSET(1)], 1) AS median_checkout_sec
FROM `yizhaporuch.ab_test_sessions`
GROUP BY device_os, test_group
ORDER BY device_os, test_group;

-- Результат (конверсія control -> treatment): Android 11,60% -> 12,07% (+0,47 п.п.); Web 9,12% -> 10,39% (+1,27 п.п.);
-- iOS 11,45% -> 13,46% (+2,01 п.п.). Сер. чек: Android 578,3 -> 576,1; Web 547,4 -> 553,4; iOS 582,7 -> 566,8.
-- Медіана checkout 82-83 -> 70 с на всіх пристроях. Групи збалансовані за пристроями в обох групах.

-- Row	device_os	test_group	sessions	conversion_pct	avg_order_value	median_checkout_sec
-- 1	Android	    control	    7042	    11.6	        578.3	        83.0
-- 2	Android	    treatment	7267	    12.07	        576.1	        70.0
-- 3	Web	        control	    2138	    9.12	        547.4	        83.0
-- 4	Web	        treatment	2195	    10.39	        553.4	        70.0
-- 5	iOS	        control	    6622	    11.45	        582.7	        82.0
-- 6	iOS	        treatment	6736	    13.46	        566.8	        70.0	

-- Відповідь КП7 (попередня, остаточно після тестів у Python 4.5-4.9): новий checkout підвищує конверсію з 11,20% до 12,42%
-- (+1,22 п.п., +10,9%) і скорочує медіану часу checkout з 83 до 70 с, середній чек майже не змінюється (577 -> 569 грн);
-- найсильніший ефект на iOS (+2,0 п.п.), слабший на Web (+1,3 п.п.) і Android (+0,5 п.п.);
-- обмеження: 5 293 клієнти бачили обидва варіанти.


-- КП7в. Стійкість (1): скільки клієнтів у тесті, скільки з них бачили обидва варіанти, скільки сесій на клієнта.
WITH cg AS (
  SELECT customer_id,
         COUNT(DISTINCT test_group) AS groups_n,
         COUNT(*) AS sessions_n
  FROM `yizhaporuch.ab_test_sessions`
  GROUP BY customer_id
)
SELECT
  COUNT(*) AS customers,
  COUNTIF(groups_n > 1) AS in_both_groups,
  ROUND(AVG(sessions_n), 1) AS avg_sessions_per_customer
FROM cg;

-- Результат: 6 176 клієнтів у тесті, з них 5 293 (85,7%) бачили обидва варіанти; у середньому 5,2 сесії на клієнта.

-- Row	customers	in_both_groups	avg_sessions_per_customer
-- 1	6176	    5293	        5.2	

-- КП7г. Стійкість (2): конверсія лише серед клієнтів, що бачили один варіант.
WITH cg AS (
  SELECT customer_id, COUNT(DISTINCT test_group) AS groups_n
  FROM `yizhaporuch.ab_test_sessions`
  GROUP BY customer_id
)
SELECT
  a.test_group,
  COUNT(*) AS sessions,
  SUM(a.converted) AS conversions,
  ROUND(100 * AVG(a.converted), 2) AS conversion_pct
FROM `yizhaporuch.ab_test_sessions` a
JOIN cg ON cg.customer_id = a.customer_id
WHERE cg.groups_n = 1
GROUP BY a.test_group
ORDER BY a.test_group;

-- Результат (клієнти, що бачили один варіант: 883 клієнти, 2 444 сесії = 7,6% усіх): control 11,31% (135 з 1 194),
-- treatment 12,48% (156 з 1 250), приріст +1,17 п.п., майже як у повних даних (+1,22 п.п.).
-- Вибірка мала, тож окремо значущість не підтверджує (груба оцінка z ~ 0,9); підтвердження в Python.

-- Row	test_group	sessions	conversions	conversion_pct
-- 1	control	    1194	    135	        11.31
-- 2	treatment	1250	    156	        12.48	

-- обмеження: 5 293 клієнти (85,7%) бачили обидва варіанти; для них порівняння клієнта із самим собою дає +1,38 п.п. (11,06% -> 12,44%),
-- для підвибірки без перетину +1,17 п.п.


-- КП7д. Стійкість (3): для клієнтів, що бачили обидва варіанти, порівнюємо конверсію кожного клієнта
-- в control і в treatment (середнє по клієнтах).
WITH cust AS (
  SELECT customer_id, test_group, AVG(converted) AS conv
  FROM `yizhaporuch.ab_test_sessions`
  GROUP BY customer_id, test_group
),
both_groups AS (
  SELECT
    customer_id,
    MAX(IF(test_group = 'control', conv, NULL)) AS control_conv,
    MAX(IF(test_group = 'treatment', conv, NULL)) AS treatment_conv
  FROM cust
  GROUP BY customer_id
  HAVING COUNT(*) = 2
)
SELECT
  COUNT(*) AS customers,
  ROUND(100 * AVG(control_conv), 2) AS avg_control_pct,
  ROUND(100 * AVG(treatment_conv), 2) AS avg_treatment_pct,
  ROUND(100 * AVG(treatment_conv - control_conv), 2) AS avg_diff_pp
FROM both_groups;

-- Результат: 5 293 клієнти, що бачили обидва варіанти: середня конверсія клієнта в control 11,06%, в treatment 12,44%,
-- середня різниця +1,38 п.п. Порівняння "клієнт із самим собою" підтверджує напрямок і розмір ефекту; значущість - у Python.

-- Row	customers	avg_control_pct	avg_treatment_pct	avg_diff_pp
-- 1	5293	    11.06	        12.44	            1.38	
