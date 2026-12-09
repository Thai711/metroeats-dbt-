-- stg_drivers: one row per driver.
select
    driver_id,
    driver_name,
    vehicle_type,
    region,
    cast(hire_date as date) as hire_date,
    status
from {{ source('metroeats_raw', 'drivers') }}
