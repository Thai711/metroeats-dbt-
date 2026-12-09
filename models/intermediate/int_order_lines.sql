-- int_order_lines: order lines with money columns calculated once, so the marts reuse them.
-- gross = unit_price x quantity; an unrecorded discount counts as 0 (flagged separately).
select
    o.order_id,
    o.line_no,
    o.order_datetime,
    cast(o.order_datetime as date)                         as order_date,
    o.customer_id,
    o.restaurant_id,
    o.driver_id,
    o.item_id,
    o.order_status,
    o.payment_method,
    o.quantity,
    o.unit_price,
    o.unit_price * o.quantity                              as gross_amount,
    coalesce(o.discount, 0)                                as discount_amount,
    o.discount is null                                     as discount_was_null,
    o.unit_price * o.quantity - coalesce(o.discount, 0)    as net_amount,
    -- quantity = 99 is a sentinel/test value (62 lines, 46.8% of all revenue in the export)
    o.quantity = 99                                        as is_quantity_outlier
from {{ ref('stg_orders') }} as o
