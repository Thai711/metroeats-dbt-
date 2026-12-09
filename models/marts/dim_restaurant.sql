-- dim_restaurant: restaurant dimension with mixed SCD types. City/state are denormalized
-- onto the dimension (no zip_code join at query time). Restaurants 41/42 are excluded.
--   Type 2 (from snap_restaurant): commission_rate, is_active, zip, city, state
--   Type 1 (current value from stg_restaurants): restaurant_name, cuisine
with versions as (

    select
        s.restaurant_id,
        s.zip,
        s.city,
        s.state,
        s.commission_rate,
        s.is_active,
        s.dbt_valid_from,
        s.dbt_valid_to,
        row_number() over (partition by s.restaurant_id order by s.dbt_valid_from) as version_no
    from {{ ref('snap_restaurant') }} as s
    where not s.is_reentered_copy

)

select
    cast(row_number() over (order by v.restaurant_id, v.dbt_valid_from) as integer) as restaurant_key,
    cast(v.restaurant_id as integer)                      as restaurant_natural_key,
    r.restaurant_name,
    r.cuisine,
    v.zip,
    v.city,
    v.state,
    v.commission_rate,
    v.is_active,
    case when v.version_no = 1 then date '1900-01-01'
         else cast(v.dbt_valid_from as date) end          as effective_date,
    coalesce(cast(v.dbt_valid_to as date), date '9999-12-31') as expiration_date,
    case when v.dbt_valid_to is null then 'Y' else 'N' end as is_current
from versions as v
join {{ ref('stg_restaurants') }} as r on r.restaurant_id = v.restaurant_id
