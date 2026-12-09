-- Custom test (business rule): the line fact has ONE row per (order_id, line_no).
-- WHY: the declared grain is "one row per order line item". A repeated pair means a join
-- fanned out, and every SUM of quantity or net_amount would be inflated.
-- Returns the offending pairs; the test passes when no rows come back.
select order_id, line_no, count(*) as copies
from {{ ref('fct_order_line') }}
group by order_id, line_no
having count(*) > 1
