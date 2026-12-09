-- Custom test (SCD rule): every natural key has exactly one open (is_current = 'Y') version
-- in each Type 2 dimension.
-- WHY: two open versions would make a point-in-time join match twice, duplicating fact rows;
-- zero open versions would make the key disappear from "current" reports.
select 'dim_customer' as dimension, customer_natural_key as natural_key,
       sum(case when is_current = 'Y' then 1 else 0 end) as current_rows
from {{ ref('dim_customer') }} group by customer_natural_key
having sum(case when is_current = 'Y' then 1 else 0 end) <> 1
union all
select 'dim_driver', driver_natural_key, sum(case when is_current = 'Y' then 1 else 0 end)
from {{ ref('dim_driver') }} group by driver_natural_key
having sum(case when is_current = 'Y' then 1 else 0 end) <> 1
union all
select 'dim_restaurant', restaurant_natural_key, sum(case when is_current = 'Y' then 1 else 0 end)
from {{ ref('dim_restaurant') }} group by restaurant_natural_key
having sum(case when is_current = 'Y' then 1 else 0 end) <> 1
