"""Run the three window-function queries and print the results (for the query-results screenshot).
Usage (from the project folder): python scripts/run_queries.py"""
import duckdb, pathlib, re
root = pathlib.Path(__file__).resolve().parent.parent
sql = (root / "queries" / "20_window_function_queries.sql").read_text(encoding="utf-8")
con = duckdb.connect(str(root / "metroeats.duckdb"), read_only=True)
con.execute("set schema='analytics'")
for block in re.split(r"\n(?=-- Q\d:)", sql)[1:]:
    print("\n" + block.splitlines()[0])
    print(con.execute(block).fetchdf().to_string(index=False))
