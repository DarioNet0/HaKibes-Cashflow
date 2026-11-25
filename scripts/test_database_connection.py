import os
from dotenv import load_dotenv
import psycopg

load_dotenv()

conn = psycopg.connect(
    host="localhost",
    port=5433,
    dbname=os.getenv("POSTGRES_DB"),
    user=os.getenv("POSTGRES_USER"),
    password=os.getenv("POSTGRES_PASSWORD"),
)

cursor = conn.cursor()

cursor.execute("select version();")
print(cursor.fetchone()[0])

cursor.execute("select table_name from information_schema.tables where table_schema = 'bronze'")
rows = cursor.fetchall()

for row in rows:
    print(row[0])

conn.close()