-- 20_window_function_queries.sql | MetroEats Milestone 3: analytical queries on the star schema
-- Run against the dbt marts (schema analytics in DuckDB, or star in PostgreSQL).
-- Revenue rules (same as Milestone 2): delivered orders only; quantity = 99 lines excluded.

-- Q1: Which 3 items sell the most in each category, and how do they rank?
--     Technique: DENSE_RANK() ranking inside a CTE, PARTITION BY category.
WITH item_sales AS (
    SELECT i.item_category,
           i.item_name,
           SUM(f.net_amount)  AS net_sales,
           SUM(f.quantity)    AS units_sold
    FROM fct_order_line AS f
    JOIN dim_item       AS i ON i.item_key = f.item_key
    WHERE f.order_status = 'delivered'
      AND NOT f.is_quantity_outlier
    GROUP BY i.item_category, i.item_name
),
ranked AS (
    SELECT item_category, item_name, net_sales, units_sold,
           DENSE_RANK() OVER (PARTITION BY item_category ORDER BY net_sales DESC) AS sales_rank
    FROM item_sales
)
SELECT item_category, sales_rank, item_name, ROUND(net_sales, 2) AS net_sales, units_sold
FROM ranked
WHERE sales_rank <= 3
ORDER BY item_category, sales_rank, item_name;

-- Q2: For each restaurant city, show monthly net sales, a running total through the year,
--     and a 3-month moving average, using only complete months.
--     Technique: SUM() OVER (... ORDER BY) running total and AVG() OVER (ROWS BETWEEN ...) moving average.
WITH monthly AS (
    SELECT r.city                     AS restaurant_city,
           d.month_start,
           d.year_number,
           SUM(f.net_amount)          AS monthly_net_sales
    FROM fct_order_line   AS f
    JOIN dim_restaurant   AS r ON r.restaurant_key = f.restaurant_key
    JOIN dim_date         AS d ON d.date_key       = f.date_key
    WHERE f.order_status = 'delivered'
      AND NOT f.is_quantity_outlier
      AND NOT d.is_partial_month                         -- drop Feb 2025 (4 days of data)
    GROUP BY r.city, d.month_start, d.year_number
)
SELECT restaurant_city,
       month_start,
       ROUND(monthly_net_sales, 2) AS monthly_net_sales,
       ROUND(SUM(monthly_net_sales) OVER (
                 PARTITION BY restaurant_city, year_number
                 ORDER BY month_start), 2)               AS ytd_net_sales,
       ROUND(AVG(monthly_net_sales) OVER (
                 PARTITION BY restaurant_city
                 ORDER BY month_start
                 ROWS BETWEEN 2 PRECEDING AND CURRENT ROW), 2) AS moving_avg_3m
FROM monthly
WHERE restaurant_city IN ('Austin', 'Phoenix')
ORDER BY restaurant_city, month_start;

-- Q3: How many days pass between a customer's consecutive delivered orders, by loyalty tier?
--     Technique: LAG() to compare each order with the customer's previous one (inside a CTE).
--     Uses fct_order (order grain) and the point-in-time tier on each order.
WITH customer_orders AS (
    SELECT c.customer_natural_key,
           c.loyalty_tier,
           d.full_date                                         AS order_date,
           LAG(d.full_date) OVER (
               PARTITION BY c.customer_natural_key
               ORDER BY d.full_date, o.order_id)                AS previous_order_date
    FROM fct_order    AS o
    JOIN dim_customer AS c ON c.customer_key = o.customer_key
    JOIN dim_date     AS d ON d.date_key     = o.date_key
    WHERE o.order_status = 'delivered'
)
SELECT loyalty_tier,
       COUNT(previous_order_date)                                       AS repeat_orders,
       ROUND(AVG(order_date - previous_order_date), 1)                  AS avg_days_between_orders,
       MAX(order_date - previous_order_date)                            AS longest_gap_days
FROM customer_orders
WHERE previous_order_date IS NOT NULL
GROUP BY loyalty_tier
ORDER BY CASE loyalty_tier WHEN 'Gold' THEN 1 WHEN 'Silver' THEN 2 ELSE 3 END;
