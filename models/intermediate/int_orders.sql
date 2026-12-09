-- int_orders: one row per order. Tip is an ORDER-level value repeated on every line in the
-- export, so it is taken once per order here (max() of identical values) and never summed
-- over lines. This is the fix for the tip double-counting found in Milestone 2 (C2).
with order_header as (

    select
        order_id,
        min(order_datetime)                  as order_datetime,
        min(customer_id)                     as customer_id,
        min(restaurant_id)                   as restaurant_id,
        min(driver_id)                       as driver_id,
        min(order_status)                    as order_status,
        min(payment_method)                  as payment_method,
        max(tip)                             as tip
    from {{ ref('stg_orders') }}
    group by order_id

),

line_totals as (

    select
        order_id,
        count(*)                                                   as line_count,
        sum(gross_amount)                                          as gross_amount,
        sum(discount_amount)                                       as discount_amount,
        sum(net_amount)                                            as net_amount,
        sum(case when is_quantity_outlier then 1 else 0 end)       as outlier_line_count
    from {{ ref('int_order_lines') }}
    group by order_id

)

select
    h.order_id,
    h.order_datetime,
    cast(h.order_datetime as date)           as order_date,
    h.customer_id,
    h.restaurant_id,
    h.driver_id,
    h.order_status,
    h.payment_method,
    coalesce(h.tip, 0)                       as tip_amount,
    h.tip is not null                        as tip_was_recorded,
    t.line_count,
    t.gross_amount,
    t.discount_amount,
    t.net_amount,
    t.outlier_line_count
from order_header as h
join line_totals  as t on t.order_id = h.order_id
