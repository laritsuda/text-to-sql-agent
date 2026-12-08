from pathlib import Path
import duckdb

DATA_FOLDER = Path("data/ecommerce_olist_data")   # where the CSVs are
DB_PATH = "data/olist.duckdb"                     # the database file we'll create

con = duckdb.connect(DB_PATH)   # opens the database (creates it if it doesn't exist)

for csv_file in sorted(DATA_FOLDER.glob("*.csv")):   # goes through each CSV, one at a time
    # turns "olist_orders_dataset" into "orders"
    table_name = csv_file.stem.replace("olist_", "").replace("_dataset", "")

    # creates a table from the CSV
    con.execute(f"CREATE OR REPLACE TABLE {table_name} AS SELECT * FROM read_csv_auto('{csv_file}')")

    # counts the rows to confirm it worked
    rows = con.execute(f"SELECT COUNT(*) FROM {table_name}").fetchone()[0]
    print(f"{table_name}: {rows} rows")

con.close()   # closes the database