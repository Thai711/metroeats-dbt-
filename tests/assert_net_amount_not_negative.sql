-- Custom test (business rule): net_amount = unit_price x quantity - discount must be >= 0.
-- WHY: a discount larger than the line gross would create negative revenue for a line and
-- understate restaurant net sales and commission (Q1, Q8).
select order_id, line_no, gross_amount, discount_amount, net_amount
from {{ ref('fct_order_line') }}
where net_amount < 0
