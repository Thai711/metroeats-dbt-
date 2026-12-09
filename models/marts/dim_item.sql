-- dim_item: Type 1 item dimension built from the orders extract (one row per item_id).
-- unit_price is the item's list price; the price actually charged on each line is kept on the fact.
select
    cast(row_number() over (order by item_id) as integer) as item_key,
    item_id                                               as item_natural_key,
    max(item_name)                                        as item_name,
    max(item_category)                                    as item_category,
    max(unit_price)                                       as list_price
from {{ ref('stg_orders') }}
group by item_id
