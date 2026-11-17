"""Load store.csv and train.csv into the MySQL database created by sql/schema.sql.

Usage (from the project root):
    pip install sqlalchemy pymysql
    set MYSQL_PASSWORD=your_password        (cmd)   or   $env:MYSQL_PASSWORD="your_password"   (PowerShell)
    python src/load_to_mysql.py

Never write your password in this file or commit it to GitHub.
"""
import os
from pathlib import Path

import pandas as pd
from sqlalchemy import create_engine, text
from sqlalchemy.engine import URL

ROOT = Path(__file__).resolve().parent.parent
RAW = ROOT / "data" / "raw"

USER = os.environ.get("MYSQL_USER", "root")
PASSWORD = os.environ.get("MYSQL_PASSWORD")
HOST = os.environ.get("MYSQL_HOST", "localhost")
DATABASE = "retail_sales_db"

if PASSWORD is None:
    raise SystemExit("Set the MYSQL_PASSWORD environment variable first.")

engine = create_engine(
    URL.create(
        "mysql+pymysql",
        username=USER,
        password=PASSWORD,
        host=HOST,
        database=DATABASE,
    )
)


def to_none(df: pd.DataFrame) -> pd.DataFrame:
    """Turn NaN into None so MySQL stores NULL."""
    return df.astype(object).where(df.notna(), None)


# ---- stores ----
stores = pd.read_csv(RAW / "store.csv").rename(
    columns={
        "Store": "store_id",
        "StoreType": "store_type",
        "Assortment": "assortment",
        "CompetitionDistance": "competition_distance",
        "CompetitionOpenSinceMonth": "competition_open_since_month",
        "CompetitionOpenSinceYear": "competition_open_since_year",
        "Promo2": "promo2",
        "Promo2SinceWeek": "promo2_since_week",
        "Promo2SinceYear": "promo2_since_year",
        "PromoInterval": "promo_interval",
    }
)
for col in [
    "competition_distance",
    "competition_open_since_month",
    "competition_open_since_year",
    "promo2_since_week",
    "promo2_since_year",
]:
    stores[col] = stores[col].astype("Int64")

# ---- sales ----
sales = pd.read_csv(RAW / "train.csv", low_memory=False).rename(
    columns={
        "Store": "store_id",
        "DayOfWeek": "day_of_week",
        "Date": "sale_date",
        "Sales": "sales",
        "Customers": "customers",
        "Open": "is_open",
        "Promo": "promo",
        "StateHoliday": "state_holiday",
        "SchoolHoliday": "school_holiday",
    }
)
sales["sale_date"] = pd.to_datetime(sales["sale_date"]).dt.date
sales["state_holiday"] = sales["state_holiday"].astype(str)

# ---- load (stores first, because sales references stores) ----
with engine.begin() as conn:
    conn.execute(text("DELETE FROM sales"))
    conn.execute(text("DELETE FROM stores"))

to_none(stores).to_sql("stores", engine, if_exists="append", index=False)
print(f"Loaded {len(stores):,} rows into stores")

sales.to_sql("sales", engine, if_exists="append", index=False, chunksize=10000)
print(f"Loaded {len(sales):,} rows into sales")

with engine.connect() as conn:
    for table in ("stores", "sales"):
        count = conn.execute(text(f"SELECT COUNT(*) FROM {table}")).scalar()
        print(f"{table}: {count:,} rows in MySQL")
