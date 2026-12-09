-- Custom test (cross-source check): the price charged on every order line equals the
-- catalogue base_price for that item.
-- WHY: if prices drift, "net sales" computed from unit_price would no longer match the menu.
select o.order_id, o.line_no, o.item_id, o.unit_price, m.base_price
from {{ ref('stg_orders') }} as o
join {{ ref('stg_menu_items') }} as m on m.item_id = o.item_id
where o.unit_price <> m.base_price
