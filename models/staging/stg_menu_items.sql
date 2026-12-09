-- stg_menu_items: one row per menu item from the catalogue file. It is used only as a
-- price cross-check (see tests/assert_unit_price_matches_catalogue.sql); the item dimension
-- is built from the orders extract because menu_items.restaurant_id disagrees with the
-- restaurant on most order lines (Milestone 1, Observation 3).
select
    item_id,
    restaurant_id,
    item_name,
    item_category,
    cast(base_price as decimal(8, 2)) as base_price
from {{ source('metroeats_raw', 'menu_items') }}
