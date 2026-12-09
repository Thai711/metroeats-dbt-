-- fct_order_line: grain = ONE ROW PER ORDER LINE ITEM (order_id + line_no).
-- Additive measures: quantity, gross_amount, discount_amount, net_amount.
-- Non-additive: unit_price (a rate; never SUM it). Tip is NOT here: it lives at order grain
-- in fct_order, so a SUM over this table can never repeat the C2 tip mistake.
-- Dimension keys are point-in-time: the order date picks the dimension version in force.
select
    l.order_id,
    l.line_no,
    cast(strftime(l.order_date, '%Y%m%d') as integer)       as date_key,
    c.customer_key,
    r.restaurant_key,
    d.driver_key,
    i.item_key,
    l.order_status,
    l.payment_method,
    l.quantity,
    l.unit_price,
    l.gross_amount,
    l.discount_amount,
    l.net_amount,
    l.discount_was_null,
    l.is_quantity_outlier
from {{ ref('int_order_lines') }} as l
join {{ ref('dim_customer') }}   as c
  on c.customer_natural_key = l.customer_id
 and l.order_date >= c.effective_date and l.order_date < c.expiration_date
join {{ ref('dim_restaurant') }} as r
  on r.restaurant_natural_key = l.restaurant_id
 and l.order_date >= r.effective_date and l.order_date < r.expiration_date
join {{ ref('dim_driver') }}     as d
  on d.driver_natural_key = l.driver_id
 and l.order_date >= d.effective_date and l.order_date < d.expiration_date
join {{ ref('dim_item') }}       as i
  on i.item_natural_key = l.item_id
