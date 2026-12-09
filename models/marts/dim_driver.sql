-- dim_driver: driver dimension with mixed SCD types.
--   Type 2 (from snap_driver): status, region, vehicle_type
--   Type 1 (current value from stg_drivers): driver_name
--   Type 0: hire_date
with versions as (

    select
        s.driver_id,
        s.vehicle_type,
        s.region,
        s.status,
        s.hire_date,
        s.dbt_valid_from,
        s.dbt_valid_to,
        row_number() over (partition by s.driver_id order by s.dbt_valid_from) as version_no
    from {{ ref('snap_driver') }} as s

)

select
    cast(row_number() over (order by v.driver_id, v.dbt_valid_from) as integer) as driver_key,
    cast(v.driver_id as integer)                          as driver_natural_key,
    d.driver_name,
    v.vehicle_type,
    v.region,
    v.hire_date,
    v.status,
    case when v.version_no = 1 then date '1900-01-01'
         else cast(v.dbt_valid_from as date) end          as effective_date,
    coalesce(cast(v.dbt_valid_to as date), date '9999-12-31') as expiration_date,
    case when v.dbt_valid_to is null then 'Y' else 'N' end as is_current
from versions as v
join {{ ref('stg_drivers') }} as d on d.driver_id = v.driver_id
