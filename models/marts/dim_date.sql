-- dim_date: one row per calendar day covering the export (+ the rest of its last month).
-- is_partial_month flags months that the export does not fully cover (Feb 2025 ends on the 4th),
-- the fix for the false -91.9% month-over-month "collapse" found in Milestone 2 (Q4).
with bounds as (

    select
        min(cast(order_datetime as date))                                       as first_day,
        max(cast(order_datetime as date))                                       as last_data_day,
        cast(date_trunc('month', max(order_datetime)) + interval 1 month - interval 1 day as date) as last_day
    from {{ ref('stg_orders') }}

),

days as (

    select cast(d.range as date) as full_date, b.last_data_day
    from bounds as b,
         range(cast(date_trunc('month', b.first_day) as date), b.last_day + 1, interval 1 day) as d

)

select
    cast(strftime(full_date, '%Y%m%d') as integer)          as date_key,
    full_date,
    year(full_date)                                         as year_number,
    quarter(full_date)                                      as quarter_number,
    month(full_date)                                        as month_number,
    strftime(full_date, '%B')                               as month_name,
    cast(date_trunc('month', full_date) as date)            as month_start,
    day(full_date)                                          as day_of_month,
    isodow(full_date)                                       as day_of_week_number,
    strftime(full_date, '%A')                               as day_of_week_name,
    isodow(full_date) in (6, 7)                             as is_weekend,
    -- a month is partial when it ends after the last day of data
    cast(date_trunc('month', full_date) as date)
        = cast(date_trunc('month', last_data_day) as date)
      and last_data_day < cast(date_trunc('month', last_data_day) + interval 1 month - interval 1 day as date)
                                                            as is_partial_month
from days
