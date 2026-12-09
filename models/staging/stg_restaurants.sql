-- stg_restaurants: one row per restaurant, with is_active cast to a real boolean.
select
    restaurant_id,
    restaurant_name,
    cuisine,
    cast(zip as varchar)                  as zip,
    city,
    state,
    cast(commission_rate as decimal(4, 2)) as commission_rate,
    is_active = 1                          as is_active,
    -- restaurants 41 and 42 are re-entered copies of existing brands and have no orders
    -- (Milestone 1 design decision log); they are flagged here and filtered in the mart
    restaurant_id in (41, 42)              as is_reentered_copy
from {{ source('metroeats_raw', 'restaurants') }}
