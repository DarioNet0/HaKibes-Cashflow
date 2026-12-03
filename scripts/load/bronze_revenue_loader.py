import csv
import os
from pathlib import Path

from dotenv import load_dotenv
import psycopg


PROJECT_ROOT = Path(__file__).resolve().parents[2]
REVENUE_FILE = PROJECT_ROOT / "data" / "raw" / "RevenueData.csv"

INSERT_SQL = """
    insert into bronze.revenue(
        sale_id,
        sale_date,
        customer_id,
        customer_type,
        customer_name,
        document,
        email,
        address,
        sale_category,
        product,
        unit_price,
        quantity,
        payment_method,
        sale_amount,
        phone
    )
    values (
        %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s
    )
"""

TRUNCATE_REVENUE_SQL = "truncate table bronze.revenue"

load_dotenv(PROJECT_ROOT / ".env")

with open(REVENUE_FILE, newline="", encoding="utf-8-sig") as f:
    reader = csv.DictReader(f)
    rows = [
        (
            row["sale_id"],
            row["sale_date"],
            row["customer_id"],
            row["customer_type"],
            row["customer_name"],
            row["document"],
            row["email"],
            row["address"],
            row["sale_category"],
            row["product"],
            row["unit_price"],
            row["quantity"],
            row["payment_method"],
            row["sale_amount"],
            row["phone"]
        )
        for row in reader
    ]

conn = psycopg.connect(
    host=os.getenv("POSTGRES_HOST", "localhost"),
    port=int(os.getenv("POSTGRES_PORT", "5433")),
    dbname=os.getenv("POSTGRES_DB"),
    user=os.getenv("POSTGRES_USER"),
    password=os.getenv("POSTGRES_PASSWORD"),
)

cursor = conn.cursor()

try:
    cursor.execute(TRUNCATE_REVENUE_SQL)
    cursor.executemany(INSERT_SQL, rows)
    conn.commit()
    print(f"{len(rows)} rows inserted")

except psycopg.Error as e:
    conn.rollback()
    print(f"load failed, nothing was saved: {e}")
    raise

finally:
    conn.close()