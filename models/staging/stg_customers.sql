-- stg_customers: one row per customer from the customer master (city/state come from here,
-- which removes the stray 'Round Rock' value on customer 5 in the orders export).
select
    customer_id,
    first_name,
    last_name,
    email,
    phone,
    cast(zip as varchar)          as zip,
    city,
    state,
    loyalty_tier,
    cast(signup_date as date)     as signup_date
from {{ source('metroeats_raw', 'customers') }}
