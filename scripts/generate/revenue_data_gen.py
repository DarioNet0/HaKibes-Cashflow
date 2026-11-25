from collections import OrderedDict
from datetime import date
from pathlib import Path

import pandas as pd
from faker import Faker
from faker.providers import DynamicProvider

fake = Faker("pt_BR")
Faker.seed(42)

PROJECT_DIR = Path(__file__).resolve().parents[2]
RAW_DIR = PROJECT_DIR / "data" / "raw"

fake.add_provider(DynamicProvider(
    provider_name="payment_method",
    elements=["PIX", "Credit Card", "Debit Card", "Boleto", "Gift Card"],
))

product_prices = {
    "Kibe de carne": 12.00,
    "Kibe de queijo": 15.00,
    "Bolinho de arroz": 43.00,
    "Bolinho de mandioca": 13.00,
    "Bolinho de bacalhau": 24.00,
    "Bolinha de queijo": 14.00,
}


def make_customer():
    customer_type = fake.random_element(OrderedDict([("Individual", 0.8), ("Company", 0.2)]))
    is_company = customer_type == "Company"
    return {
        "customer_id": fake.uuid4(),
        "customer_type": customer_type,
        "customer_name": fake.company() if is_company else fake.name(),
        "document": fake.cnpj() if is_company else fake.cpf(),
        "phone": fake.phone_number(),
        "email": fake.company_email() if is_company else fake.free_email(),
        "address": fake.address().replace("\n", ", "),
    }

customers = [make_customer() for _ in range(40)]

rows = []
for _ in range(100000):
    customer = fake.random_element(customers)
    sale_type = fake.random_element(OrderedDict([("Retail", 0.85), ("Wholesale", 0.15)]))
    quantity = (fake.random_int(min=50, max=500) if sale_type == "Wholesale"
                else fake.random_int(min=1, max=30))
    product = fake.random_element(list(product_prices))

    rows.append({
        "sale_id": fake.uuid4(),
        "sale_date": fake.date_between(start_date=date(2023, 1, 1), end_date="today"),
        **customer,
        "sale_category": f"{sale_type} - {customer['customer_type']}",
        "product": product,
        "unit_price": product_prices[product],
        "quantity": quantity,
        "payment_method": fake.payment_method(),
    })

df = pd.DataFrame(rows).sort_values("sale_date")
df["sale_amount"] = (df["unit_price"] * df["quantity"]).round(2)

RAW_DIR.mkdir(parents=True, exist_ok=True)
df.to_csv(RAW_DIR / "RevenueData.csv", index=False, encoding="utf-8-sig")

print(df.head())
print(f"Rows: {len(df)} | Missing amounts: {df['sale_amount'].isna().sum()}")