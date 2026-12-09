-- C1 on the star schema: delivered net sales by restaurant cuisine and customer city.
-- 3 tables, 2 joins (the normalized version needed 6 tables and 5 joins).
SELECT r.cuisine,
       c.city                          AS customer_city,
       SUM(f.net_amount)               AS net_sales
FROM fct_order_line AS f
JOIN dim_restaurant AS r ON r.restaurant_key = f.restaurant_key
JOIN dim_customer   AS c ON c.customer_key   = f.customer_key
WHERE f.order_status = 'delivered'
  AND NOT f.is_quantity_outlier
GROUP BY r.cuisine, c.city
ORDER BY net_sales DESC
LIMIT 10;
