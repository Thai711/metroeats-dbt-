# MetroEats dbt project (Final Project Milestone 3)

Raw CSVs (`raw_data/`) -> staging views -> intermediate views -> snapshots (SCD Type 2) -> star-schema marts.

    pip install dbt-duckdb
    python scripts/load_raw.py             # CSV -> raw schema
    dbt build --profiles-dir .             # first time: staging, snapshots, marts and tests in DAG order
    dbt run --profiles-dir .               # later runs (snapshots already exist)
    dbt test --profiles-dir .              # 43 tests
    dbt docs generate --profiles-dir .
    dbt docs serve --profiles-dir .        # lineage graph (DAG) in the browser
    python scripts/run_queries.py          # the three window-function queries

Why `dbt build` the first time: the dimensions read from snapshots, and snapshots read the staging
views, so a bare `dbt run` on an empty database cannot find the snapshot tables yet.

| Layer | Models |
|---|---|
| staging (views) | stg_orders, stg_customers, stg_restaurants, stg_drivers, stg_menu_items |
| intermediate (views) | int_order_lines, int_orders |
| snapshots (SCD2) | snap_customer, snap_driver, snap_restaurant |
| marts (tables) | dim_date, dim_customer, dim_restaurant, dim_driver, dim_item, fct_order_line, fct_order |

DDL for the same star schema (PostgreSQL): `ddl/10_create_star_schema.sql`.
Analytical queries: `queries/20_window_function_queries.sql`, `queries/21_star_vs_normalized_c1.sql`.
