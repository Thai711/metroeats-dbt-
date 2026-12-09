-- dim_customer: customer dimension with mixed SCD types (see the SCD decision table).
--   Type 2 (history kept, from snap_customer): loyalty_tier, zip, city, state
--   Type 1 (always the current value, from stg_customers): first_name, last_name, email, phone
--   Type 0 (never changes): signup_date
-- effective_date of the FIRST version is 1900-01-01 so every historical order finds a row
-- (the extract has no earlier history). expiration_date is exclusive: 9999-12-31 = open.
with versions as (

    select
        s.customer_id,
        s.zip,
        s.city,
        s.state,
        s.loyalty_tier,
        s.signup_date,
        s.dbt_valid_from,
        s.dbt_valid_to,
        row_number() over (partition by s.customer_id order by s.dbt_valid_from) as version_no
    from {{ ref('snap_customer') }} as s

)

select
    cast(row_number() over (order by v.customer_id, v.dbt_valid_from) as integer) as customer_key,
    cast(v.customer_id as integer)                        as customer_natural_key,
    c.first_name,
    c.last_name,
    c.first_name || ' ' || c.last_name                    as customer_name,
    c.email,
    c.phone,
    v.zip,
    v.city,
    v.state,
    v.loyalty_tier,
    v.signup_date,
    case when v.version_no = 1 then date '1900-01-01'
         else cast(v.dbt_valid_from as date) end          as effective_date,
    coalesce(cast(v.dbt_valid_to as date), date '9999-12-31') as expiration_date,
    case when v.dbt_valid_to is null then 'Y' else 'N' end as is_current
from versions as v
join {{ ref('stg_customers') }} as c on c.customer_id = v.customer_id
