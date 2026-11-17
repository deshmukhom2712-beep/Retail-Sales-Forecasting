-- Business queries for the Rossmann retail database (MySQL 8)
-- All queries use open days with positive sales only.

USE retail_sales_db;

-- 1. Top 10 stores by total sales
SELECT store_id,
       SUM(sales)       AS total_sales,
       ROUND(AVG(sales)) AS avg_daily_sales
FROM sales
WHERE is_open = 1 AND sales > 0
GROUP BY store_id
ORDER BY total_sales DESC
LIMIT 10;

-- 2. Average sales by weekday (1 = Monday ... 7 = Sunday)
SELECT day_of_week,
       ROUND(AVG(sales)) AS avg_sales
FROM sales
WHERE is_open = 1 AND sales > 0
GROUP BY day_of_week
ORDER BY day_of_week;

-- 3. Promotion lift: average sales with vs without a promo
SELECT ROUND(AVG(CASE WHEN promo = 1 THEN sales END)) AS promo_avg_sales,
       ROUND(AVG(CASE WHEN promo = 0 THEN sales END)) AS no_promo_avg_sales,
       ROUND(100 * (AVG(CASE WHEN promo = 1 THEN sales END)
                  / AVG(CASE WHEN promo = 0 THEN sales END) - 1), 1) AS promo_lift_pct
FROM sales
WHERE is_open = 1 AND sales > 0;

-- 4. Monthly revenue trend
SELECT DATE_FORMAT(sale_date, '%Y-%m') AS month,
       SUM(sales)                       AS total_sales,
       ROUND(AVG(sales))                AS avg_daily_sales
FROM sales
WHERE is_open = 1 AND sales > 0
GROUP BY month
ORDER BY month;

-- 5. Average sales by store type and assortment
SELECT st.store_type,
       st.assortment,
       COUNT(DISTINCT st.store_id) AS stores,
       ROUND(AVG(s.sales))          AS avg_sales
FROM sales s
JOIN stores st ON st.store_id = s.store_id
WHERE s.is_open = 1 AND s.sales > 0
GROUP BY st.store_type, st.assortment
ORDER BY avg_sales DESC;

-- 6. Competition distance vs average sales
SELECT CASE
           WHEN st.competition_distance IS NULL   THEN 'Unknown'
           WHEN st.competition_distance < 1000    THEN 'Under 1 km'
           WHEN st.competition_distance < 5000    THEN '1-5 km'
           WHEN st.competition_distance < 20000   THEN '5-20 km'
           ELSE '20 km or more'
       END AS competition_band,
       COUNT(DISTINCT st.store_id) AS stores,
       ROUND(AVG(s.sales))          AS avg_sales
FROM sales s
JOIN stores st ON st.store_id = s.store_id
WHERE s.is_open = 1 AND s.sales > 0
GROUP BY competition_band
ORDER BY avg_sales DESC;

-- 7. Holiday impact: state holiday vs normal days (a = public, b = Easter, c = Christmas, 0 = none)
SELECT state_holiday,
       COUNT(*)          AS open_days,
       ROUND(AVG(sales)) AS avg_sales
FROM sales
WHERE is_open = 1 AND sales > 0
GROUP BY state_holiday
ORDER BY avg_sales DESC;

-- 8. Best store within each store type (window function)
SELECT store_type, store_id, total_sales
FROM (
    SELECT st.store_type,
           s.store_id,
           SUM(s.sales) AS total_sales,
           RANK() OVER (PARTITION BY st.store_type ORDER BY SUM(s.sales) DESC) AS rnk
    FROM sales s
    JOIN stores st ON st.store_id = s.store_id
    WHERE s.is_open = 1 AND s.sales > 0
    GROUP BY st.store_type, s.store_id
) ranked
WHERE rnk = 1
ORDER BY store_type;
