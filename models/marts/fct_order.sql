-- fct_order: grain = ONE ROW PER ORDER. Holds the order-level measure tip_amount (additive)
-- plus order totals rolled up from the lines, so tip questions never touch line grain.
select
    o.order_id,
    cast(strftime(o.order_date, '%Y%m%d') as integer)       as date_key,
    c.customer_key,
    r.restaurant_key,
    d.driver_key,
    o.order_status,
    o.payment_method,
    o.line_count,
    o.gross_amount,
    o.discount_amount,
    o.net_amount,
    o.tip_amount,
    o.tip_was_recorded,
    o.outlier_line_count
from {{ ref('int_orders') }} as o
join {{ ref('dim_customer') }}   as c
  on c.customer_natural_key = o.customer_id
 and o.order_date >= c.effective_date and o.order_date < c.expiration_date
join {{ ref('dim_restaurant') }} as r
  on r.restaurant_natural_key = o.restaurant_id
 and o.order_date >= r.effective_date and o.order_date < r.expiration_date
join {{ ref('dim_driver') }}     as d
  on d.driver_natural_key = o.driver_id
 and o.order_date >= d.effective_date and o.order_date < d.expiration_date
