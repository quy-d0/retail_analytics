import duckdb
import os

# Paths

BASE_DIR = os.path.dirname("file")
DATA_DIR = os.path.join(BASE_DIR, "data")
DB_PATH = os.path.join(BASE_DIR, "retail.duckdb")

# Connect to DuckDB
con = duckdb.connect(DB_PATH)

# Create raw schema
con.execute("CREATE SCHEMA IF NOT EXISTS raw")

TABLES = {
"customers": "raw_customers.csv",
"orders": "raw_orders.csv",
"order_items": "raw_order_items.csv",
"payments": "raw_payments.csv",
"returns": "raw_returns.csv",
"products": "raw_products.csv"
}

# Helper function

def load_csv(table_name, file_name):
    file_path = os.path.join(DATA_DIR, file_name)
    print(f"Loading {file_name} → raw.{table_name}")

    con.execute(f"""
        CREATE OR REPLACE TABLE raw.{table_name} AS
        SELECT * FROM read_csv_auto('{file_path}')
    """)

# Load all tables

for table_name, file_name in TABLES.items():
    load_csv(table_name, file_name)

print("Raw data load complete")

con.close()
