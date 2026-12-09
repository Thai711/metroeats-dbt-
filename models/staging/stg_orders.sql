-- stg_orders: one row per order line, cleaned from the denormalized export.
-- Keeps only keys and line/order-level facts; customer, restaurant and item descriptions
-- are dropped here because the master tables own them (3NF from Milestone 1).
with source_rows as (

    -- the export contains 2 exact duplicate lines; DISTINCT removes them
    select distinct * from {{ source('metroeats_raw', 'orders') }}

)

select
    order_id,
    -- the export has no line number, so one is created inside each order
    cast(row_number() over (
        partition by order_id
        order by item_id, quantity, discount
    ) as smallint)                                         as line_no,
    cast(order_datetime as timestamp)                      as order_datetime,
    customer_id,
    restaurant_id,
    driver_id,
    item_id,
    item_name,
    -- 15 casing variants -> 5 real categories
    upper(substr(item_category, 1, 1)) || lower(substr(item_category, 2)) as item_category,
    cast(unit_price as decimal(8, 2))                      as unit_price,
    quantity,
    cast(discount as decimal(8, 2))                        as discount,
    cast(tip as decimal(8, 2))                             as tip,
    lower(payment_method)                                  as payment_method,
    lower(order_status)                                    as order_status
from source_rows
