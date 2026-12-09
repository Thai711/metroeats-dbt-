-- Custom test (completeness): the line fact keeps every de-duplicated source line.
-- WHY: the point-in-time dimension joins are inner joins; if one finds no dimension version
-- the line would vanish silently. Expected 5,009 = 5,011 export rows - 2 exact duplicates.
with src as (select count(*) as n from (select distinct * from {{ source('metroeats_raw', 'orders') }}) as d),
     fct as (select count(*) as n from {{ ref('fct_order_line') }})
select src.n as source_lines, fct.n as fact_lines
from src cross join fct
where src.n <> fct.n
