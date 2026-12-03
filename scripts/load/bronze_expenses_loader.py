import csv
import os
from pathlib import Path

from dotenv import load_dotenv
import psycopg

PROJECT_ROOT = Path(__file__).resolve().parents[2]
EXPENSE_FILE = PROJECT_ROOT / "data" / "raw" / "ExpenseData.csv"

INSERT_SQL = """
    insert into bronze.expenses (
        expense_id,
        competence_date,
        payment_date,
        category,
        subcategory,
        statement_group,
        supplier_name,
        supplier_cnpj,
        payment_method,
        amount,
        status
    )
    values (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s)
"""

TRUNCATE_EXPENSES_SQL = "truncate table bronze.expenses"


load_dotenv(PROJECT_ROOT / ".env")

with open(EXPENSE_FILE, newline="", encoding="utf-8-sig") as f:
    reader = csv.DictReader(f)

    rows = [
        (
            row["expense_id"],
            row["competence_date"],
            row["payment_date"],
            row["category"],
            row["subcategory"],
            row["statement_group"],
            row["supplier_name"],
            row["supplier_cnpj"],
            row["payment_method"],
            row["amount"],
            row["status"]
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
    cursor.execute(TRUNCATE_EXPENSES_SQL)

    cursor.executemany(INSERT_SQL, rows)

    conn.commit()

    print(f"{len(rows)} rows inserted")

except psycopg.Error as e:
    conn.rollback()
    print(f"load failed, nothing was saved: {e}")
    raise

finally:
    conn.close()

