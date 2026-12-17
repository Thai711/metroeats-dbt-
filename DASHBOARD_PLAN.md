# MetroEats dashboard: build guide (Power BI Desktop)

The dashboard must query the **star schema**, not the raw tables. The seven star tables are exported to
`powerbi/data/*.csv` by `python scripts/export_star_csv.py` (run it after `dbt build`).

## 1. Load the data
1. Power BI Desktop > **Get data > Text/CSV**. Load all seven files in `powerbi/data/`.
2. **Model view.** Create these relationships (many-to-one, single direction, dimension filters the fact):

| From (many) | To (one) |
|---|---|
| fct_order_line[date_key] | dim_date[date_key] |
| fct_order_line[customer_key] | dim_customer[customer_key] |
| fct_order_line[restaurant_key] | dim_restaurant[restaurant_key] |
| fct_order_line[driver_key] | dim_driver[driver_key] |
| fct_order_line[item_key] | dim_item[item_key] |
| fct_order[date_key] | dim_date[date_key] |
| fct_order[customer_key] | dim_customer[customer_key] |
| fct_order[restaurant_key] | dim_restaurant[restaurant_key] |
| fct_order[driver_key] | dim_driver[driver_key] |

   Do **not** relate fct_order_line to fct_order: both facts connect to the same dimensions, and an extra link
   creates an ambiguous path. Take the screenshot of this Model view for the submission.
3. Data types: `full_date`, `month_start` = Date; `*_amount`, `unit_price`, `commission_rate` = Decimal;
   mark `dim_date` as the date table (Table tools > Mark as date table > full_date).
4. Sort `month_name` by `month_number`. Hide the key columns (`*_key`) from report view.
5. Paste the measures from `measures.dax` (new blank table `_Measures`).

## 2. Three views (each answers one stated business question)

**Page 1: "Can we trust the revenue number?"** (the highlighted insight)
- KPI cards: `Net Sales (Reported)`, `Net Sales (Clean)`, `Outlier Share of Net Sales`, `Flagged Lines`.
- Clustered column: month (dim_date[month_start]) by `Net Sales (Reported)` and `Net Sales (Clean)`.
- Table of flagged lines: order_id, restaurant, item, quantity, net_amount (filter `is_quantity_outlier = TRUE`).
- Numbers to expect: reported **$156,611.47**, clean **$81,744.20**, outlier share **47.8%**, **62** flagged lines.

**Page 2: "Where do net sales and commission come from?"**
- KPI cards: `Net Sales (Clean)`, `Commission (Clean)`, `Avg Order Value (Clean)`.
- Bar: `Net Sales (Clean)` by dim_restaurant[city]; bar: by dim_restaurant[cuisine] (top 10).
- Line: `Net Sales (Clean, complete months)` by month (13 complete months, Feb 2025 excluded).
- Numbers to expect: Net Sales (Clean) $81,744.20; commission $12,617.48; AOV $35.68; Austin $20,529.44, Phoenix $14,068.89, Denver $10,184.94; top cuisines Salads $9,507.45, Sushi $8,842.69, Thai $8,524.14.

**Page 3: "Who delivers, and how often do orders fail?"**
- KPI cards: `Cancel Rate`, `Delivered Orders`, `Avg Tip per Delivered Order`, `Inactive Driver Delivery Share`.
- Bar: `Delivered Orders` by dim_driver[region]; donut: by dim_driver[status].
- Bar: `Avg Tip per Delivered Order` by fct_order[payment_method].
- Numbers to expect: cancel rate 11.4%; delivered orders 2,303; avg tip $2.52; inactive drivers 767 of 2,303 delivered orders (33.3%); Central 768, South 679, West 333, East 294, North 229.

## 3. Interactivity (required: at least one filter on a dimension attribute, one aggregated fact)
- Slicers on all pages (Sync slicers): dim_restaurant[city], dim_customer[loyalty_tier], dim_date[year_number] or month.
- Every chart shows an aggregated fact (net sales, orders, commission, tips) from the star schema.

## 4. Story to tell (what a stakeholder can act on)
1. Almost half of reported revenue comes from 62 lines with quantity = 99, so the headline number is not reliable until
   order entry validates quantity (action: cap quantity at entry, fix the source).
2. On clean data, Austin and Phoenix produce 42% of net sales: focus restaurant onboarding and driver supply there.
3. A third of deliveries are made by drivers marked Inactive: the status field cannot be trusted for dispatch
   decisions until driver status history is captured (Type 2, already in the model).

## 5. Screenshots to take for the submission
Model view (relationships), each of the 3 pages, and one page with a slicer applied (shows interactivity).
