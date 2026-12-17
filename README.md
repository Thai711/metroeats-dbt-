# MetroEats: from raw CSVs to a tested star schema and dashboard

ALY6600 Final Project (Milestones 1 to 4). A dbt pipeline that turns five messy CSV exports from a food-delivery
company into a tested dimensional model (star schema) and a Power BI dashboard.

## 1. Project overview

**Business problem.** MetroEats connects customers, restaurants and drivers. Leadership wants to know where revenue
and commission come from and how deliveries perform, but the export is one wide, repeated table with data-quality
problems. The headline problem: **62 order lines with quantity = 99 make up 47.8% of delivered net sales**, so any
report built directly on the raw file is wrong.

**What this repository contains**

| Milestone | Work | Where |
|---|---|---|
| 1 | Profiling and normalization to 3NF | (SQL kept separately: `MetroEats_M1_M2_SQL`) |
| 2 | Analytical queries and normalized-vs-flat comparison | (same) |
| 3 | Star schema, dbt project, tests, window-function queries | `models/`, `snapshots/`, `tests/`, `ddl/`, `queries/` |
| 4 | Dashboard, README, presentation | `powerbi/`, this file |

## 2. Data sources

Five CSV files in `raw_data/` (5,433 rows in total), supplied by the course (`final_project.zip`):

| File | Rows | Meaning |
|---|---|---|
| `orders.csv` | 5,011 | One row per order **line**, with customer, restaurant and item attributes repeated (denormalized) |
| `customers.csv` | 200 | Customer master: name, contact, ZIP, loyalty tier, signup date |
| `restaurants.csv` | 42 | Restaurant master: cuisine, ZIP, commission rate, active flag |
| `menu_items.csv` | 150 | Item catalogue with base price |
| `drivers.csv` | 30 | Driver master: vehicle, region, hire date, status |

Order dates run from January 2024 to 4 February 2025. February 2025 is a partial month.

Main data-quality findings (from profiling in Milestone 1), and how the pipeline handles each:

| Problem | Handling |
|---|---|
| 62 lines with quantity = 99 (47.8% of delivered net sales) | Kept, flagged `is_quantity_outlier`, excluded from "clean" revenue |
| Tip repeated on every line of an order ($12,702.50 summed over lines vs $6,587.50 per order) | Tip stored once per order in `fct_order` |
| 5 spellings of order status and payment method, 15 spellings of 5 item categories | Cleaned in staging; `accepted_values` tests |
| 2 exact duplicate order lines | Removed in `stg_orders` (5,011 to 5,009 lines) |
| 'Round Rock' on one row of customer 5 (a city that conflicts with the master) | City taken from the customer master |
| 10% of customers without email, discount missing on some lines | Kept as NULL; discount counted as 0 and flagged |
| Restaurants 41 and 42 are re-entered copies with no orders | Flagged in staging, excluded from `dim_restaurant` |
| `menu_items.restaurant_id` disagrees with the restaurant on most lines | Item dimension built from the orders extract |

## 3. Dimensional model

Two fact tables and five dimensions (ERD: `docs/erd_star.webp`; DDL: `ddl/10_create_star_schema.sql`).

![Star schema ERD](docs/erd_star.webp)

| Table | Grain | Key measures |
|---|---|---|
| `fct_order_line` | one row per order line item | quantity, gross_amount, discount_amount, net_amount (additive); unit_price (non-additive) |
| `fct_order` | one row per order | tip_amount (additive at this grain only), line_count, order totals |
| `dim_date`, `dim_customer`, `dim_restaurant`, `dim_driver`, `dim_item` | | |

Why two facts: a tip belongs to the order, not the line. Putting it on the line table makes every `SUM(tip)` wrong.

## 4. Slowly changing dimension decisions

| Dimension | Type 2 (history kept) | Type 1 (overwritten) | Type 0 |
|---|---|---|---|
| `dim_customer` | loyalty_tier, zip, city, state | names, email, phone | signup_date |
| `dim_restaurant` | commission_rate, is_active, zip, city, state | restaurant_name, cuisine | |
| `dim_driver` | status, region, vehicle_type | driver_name | hire_date |
| `dim_item` | | all attributes | |

Type 2 rows carry `effective_date`, `expiration_date` (exclusive, `9999-12-31` = open) and `is_current`. Facts store the
dimension version in force on the order date (point-in-time join). Full reasoning is in the Milestone 3 report.

## 5. dbt pipeline and DAG

```mermaid
flowchart LR
  subgraph raw
    o[(raw.orders)]; c[(raw.customers)]; r[(raw.restaurants)]; m[(raw.menu_items)]; d[(raw.drivers)]
  end
  o --> stg_orders; c --> stg_customers; r --> stg_restaurants; m --> stg_menu_items; d --> stg_drivers
  stg_orders --> int_order_lines --> int_orders
  stg_customers --> snap_customer --> dim_customer
  stg_restaurants --> snap_restaurant --> dim_restaurant
  stg_drivers --> snap_driver --> dim_driver
  stg_orders --> dim_item
  dim_customer & dim_restaurant & dim_driver & dim_item --> fct_order_line
  int_order_lines --> fct_order_line
  dim_customer & dim_restaurant & dim_driver --> fct_order
  int_orders --> fct_order
  dim_date -.-> fct_order_line
```

| Layer | Materialization | Models |
|---|---|---|
| staging | view | `stg_orders`, `stg_customers`, `stg_restaurants`, `stg_drivers`, `stg_menu_items` (one per source) |
| intermediate | view | `int_order_lines`, `int_orders` |
| snapshots | table (SCD2, `check` strategy) | `snap_customer`, `snap_driver`, `snap_restaurant` |
| marts | table | `dim_*`, `fct_order_line`, `fct_order` |

Run `dbt docs generate` and `dbt docs serve`, then open the lineage graph for the interactive DAG.

## 6. Testing strategy

43 tests, all passing (`dbt test`):

| Type | Count | What it protects |
|---|---|---|
| `unique` | 10 | Surrogate keys and `fct_order.order_id`, so joins cannot fan out |
| `not_null` | 16 | Every foreign key on the fact (a NULL key means a lost line) |
| `accepted_values` | 6 | Status, payment, tier, category and SCD flag values after cleaning |
| `relationships` | 5 | Every fact key exists in its dimension |
| custom SQL (`tests/`) | 6 | Grain uniqueness, no negative net amount, tip reconciles to source ($6,587.50), one current row per SCD key, price equals catalogue, fact row count equals source (5,009) |

Each test is annotated in `models/**/*.yml` or in the SQL file with why it matters for this data.

## 7. Dashboard

Power BI, three pages built on the star schema (not the raw tables). Data are CSV exports of the seven marts
(`python scripts/export_star_csv.py` writes `powerbi/data/`). Build guide and expected numbers:
`powerbi/DASHBOARD_PLAN.md`; DAX measures: `powerbi/measures.dax`.

| Page | Question | Highlights |
|---|---|---|
| 1 | Can we trust the revenue number? | Reported $156,611 vs clean $81,744 net sales |
| 2 | Where do net sales and commission come from? | Austin and Phoenix are 42% of clean net sales; commission $12,617 |
| 3 | Who delivers, and how often do orders fail? | 11.4% cancel rate; inactive drivers made 33% of deliveries |

Slicers: restaurant city, loyalty tier, month.

## 8. Assumptions and limitations

- **quantity = 99 is treated as invalid**, not as a real order. I could not verify this with the data owner. It is flagged,
  not deleted, so the decision can be reversed in one filter.
- **Discount is assumed to be dollars.** If it is a percentage, every `net_amount` changes.
- **SCD history is synthetic at the start.** The export has only current values. Each dimension's first version starts at
  `1900-01-01`, so older orders use today's tier, status and commission rate. New changes are tracked only from the first
  `dbt snapshot` run onward.
- Restaurants 41 and 42 are excluded by hard-coded ID (documented in `stg_restaurants`).
- `dim_item` comes from the orders extract because `menu_items.restaurant_id` conflicts with order data.
- Unrecorded tips are stored as 0 with `tip_was_recorded = false`.
- The dashboard reads CSV exports, so it must be refreshed by re-running the export; it is not a live database connection.
- No incremental models or scheduling; the pipeline rebuilds everything (the data is small).
- I did not investigate the source system, so the cause of the quantity = 99 values is unknown.

## 9. Setup instructions

Requirements: Python 3.10 or newer, Git, and optionally Power BI Desktop for the dashboard.

```bash
git clone https://github.com/Thai711/metroeats-dbt-.git
cd metroeats-dbt-
pip install dbt-duckdb              # installs dbt-core and DuckDB
python scripts/load_raw.py          # loads the CSVs into the raw schema of metroeats.duckdb
dbt build --profiles-dir .          # staging, snapshots, marts and all 43 tests, in DAG order
dbt run --profiles-dir .            # later runs (snapshots already exist)
dbt test --profiles-dir .
dbt docs generate --profiles-dir .
dbt docs serve --profiles-dir .     # lineage graph at http://localhost:8080 (Ctrl+C to stop)
python scripts/run_queries.py       # three window-function queries
python scripts/export_star_csv.py   # refresh the CSVs used by the dashboard
```

Use `dbt build` the first time: the dimensions read from snapshots, and snapshots read the staging views, so a bare
`dbt run` on an empty database cannot find the snapshot tables. On Windows, if `dbt` is not found, add Python's `Scripts`
folder to PATH for the session, for example
`$env:Path += ";C:\Users\<you>\AppData\Local\Python\pythoncore-3.14-64\Scripts"`.

Expected results: `dbt build` PASS=60, `dbt run` PASS=14, `dbt test` PASS=43, 0 errors. The DDL in `ddl/` is PostgreSQL;
loading the marts into it succeeds with all constraints enabled.

## 10. Repository layout

```
raw_data/        five source CSVs
scripts/         load_raw.py, run_queries.py, export_star_csv.py
models/          staging/, intermediate/, marts/ (+ .yml with tests and annotations)
snapshots/       snap_customer, snap_driver, snap_restaurant
tests/           six custom SQL tests
ddl/             CREATE TABLE statements for the star schema (PostgreSQL)
queries/         window-function queries and the star-vs-normalized comparison
powerbi/         data exports, DAX measures, dashboard build guide
docs/            ERD image
```
