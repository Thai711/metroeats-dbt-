"""Export the seven star-schema tables from DuckDB to CSV so Power BI (or Tableau) can load
the dimensional model. Run after `dbt build`.  Usage: python scripts/export_star_csv.py"""
import duckdb, pathlib
root = pathlib.Path(__file__).resolve().parent.parent
out = root / "powerbi" / "data"
out.mkdir(parents=True, exist_ok=True)
con = duckdb.connect(str(root / "metroeats.duckdb"), read_only=True)
for t in ["dim_date", "dim_customer", "dim_restaurant", "dim_driver", "dim_item", "fct_order", "fct_order_line"]:
    path = (out / f"{t}.csv").as_posix()
    con.execute(f"copy (select * from analytics.{t} order by 1) to '{path}' (header, delimiter ',')")
    print(t, con.execute(f"select count(*) from analytics.{t}").fetchone()[0], "rows ->", path)
