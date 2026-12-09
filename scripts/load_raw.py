"""Load the five MetroEats CSV files into the raw schema (the 'EL' of ELT).
Usage (from the project folder): python scripts/load_raw.py"""
import duckdb, pathlib
root = pathlib.Path(__file__).resolve().parent.parent
con = duckdb.connect(str(root / "metroeats.duckdb"))
con.execute("create schema if not exists raw")
for t in ["orders", "customers", "restaurants", "menu_items", "drivers"]:
    path = (root / "raw_data" / f"{t}.csv").as_posix()
    con.execute(f"create or replace table raw.{t} as select * from read_csv_auto('{path}')")
    print(t, con.execute(f"select count(*) from raw.{t}").fetchone()[0], "rows")
