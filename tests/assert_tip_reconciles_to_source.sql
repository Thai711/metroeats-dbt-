-- Custom test (reconciliation): total tip in fct_order must equal the tip counted ONCE per
-- order in the raw export ($6,587.50), not the $12,702.50 you get by summing over lines.
-- WHY: this is the C2 trap from Milestone 2. If tip ever moved onto the line fact, this fails.
with source_tips as (
    select sum(t) as total_tip
    from (select order_id, max(tip) as t
          from {{ source('metroeats_raw', 'orders') }} group by order_id) as x
),
fact_tips as (
    select sum(tip_amount) as total_tip from {{ ref('fct_order') }}
)
select s.total_tip as source_tip, f.total_tip as fact_tip
from source_tips as s cross join fact_tips as f
where s.total_tip <> f.total_tip
