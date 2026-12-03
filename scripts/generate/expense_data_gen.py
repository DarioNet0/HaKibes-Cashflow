from datetime import date, timedelta
from pathlib import Path

import pandas as pd
from faker import Faker

fake = Faker("pt_BR")
Faker.seed(42)

START_DATE = date(2023, 1, 1)
END_DATE = date.today()
YEARLY_INFLATION = 0.05
YEARLY_GROWTH = 0.10     # raw material purchases follow sales growth
DAS_RATE = 0.06          # Simples Nacional tax: 6% of the month's revenue
PROJECT_DIR = Path(__file__).resolve().parents[2]
RAW_DIR = PROJECT_DIR / "data" / "raw"
REVENUE_FILE = RAW_DIR / "RevenueData.csv"

rows = []


def weighted_choice(weights):
    """Pick a key from {value: probability}. fake.random_element ignores the weights."""
    return fake.random.choices(list(weights), weights=list(weights.values()))[0]


def make_supplier():
    return {"supplier_name": fake.company(), "supplier_cnpj": fake.cnpj()}


def random_amount(low, high):
    return round(fake.random.uniform(low, high), 2)


def add_expense(competence_date, category, subcategory, statement_group,
                supplier, amount, payment_method, term_days=0):
    payment_date = competence_date + timedelta(days=term_days)
    rows.append({
        "expense_id": fake.uuid4(),
        "competence_date": competence_date,
        "payment_date": payment_date,
        "category": category,
        "subcategory": subcategory,
        "statement_group": statement_group,
        **supplier,
        "payment_method": payment_method,
        "amount": amount,
        "status": "Paid" if payment_date <= END_DATE else "Open",
    })


def month_starts(start, end):
    current = start.replace(day=1)
    while current <= end:
        yield current
        current = (current.replace(day=28) + timedelta(days=4)).replace(day=1)

monthly_expenses = [
    ("Rent", "Store rent", "Operating Expenses", 5, 3500, 3500, "Bank Transfer"),
    ("Payroll", "Staff salaries", "Operating Expenses", 5, 9000, 9600, "Bank Transfer"),
    ("Utilities", "Electricity", "Operating Expenses", 10, 600, 1100, "Boleto"),
    ("Utilities", "Water", "Operating Expenses", 10, 150, 300, "Boleto"),
    ("Utilities", "Cooking gas", "Operating Expenses", 15, 300, 650, "PIX"),
    ("Utilities", "Internet and phone", "Operating Expenses", 10, 180, 180, "Boleto"),
    ("Services", "Accounting", "Administrative Expenses", 10, 800, 800, "PIX"),
]
monthly_suppliers = {item[1]: make_supplier() for item in monthly_expenses}

for month in month_starts(START_DATE, END_DATE):
    inflation = (1 + YEARLY_INFLATION) ** (month.year - START_DATE.year)
    for category, subcategory, group, day, low, high, method in monthly_expenses:
        competence = month.replace(day=day)
        if competence > END_DATE:
            continue
        amount = round(random_amount(low, high) * inflation, 2)
        add_expense(competence, category, subcategory, group,
                    monthly_suppliers[subcategory], amount, method)

raw_materials = {
    "Wheat flour": ("Raw Materials", 200, 600),
    "Ground beef": ("Raw Materials", 400, 1200),
    "Cheese": ("Raw Materials", 300, 900),
    "Salted cod": ("Raw Materials", 500, 1500),
    "Cassava": ("Raw Materials", 100, 300),
    "Rice": ("Raw Materials", 80, 250),
    "Frying oil": ("Raw Materials", 150, 400),
    "Boxes and bags": ("Packaging", 100, 350),
}
material_suppliers = {name: make_supplier() for name in raw_materials}
payment_terms = {0: 0.4, 14: 0.3, 28: 0.3}  # days to pay

week = START_DATE
while week <= END_DATE:
    for subcategory, (category, low, high) in raw_materials.items():
        if fake.random.random() < 0.8:  # 80% chance the item is bought this week
            purchase_date = week + timedelta(days=fake.random_int(min=0, max=5))
            if purchase_date > END_DATE:
                continue
            term = weighted_choice(payment_terms)
            growth = (1 + YEARLY_GROWTH) ** ((purchase_date - START_DATE).days / 365)
            add_expense(purchase_date, category, subcategory, "Cost of Goods Sold",
                        material_suppliers[subcategory],
                        round(random_amount(low, high) * growth, 2),
                        "PIX" if term == 0 else "Boleto", term)
    week += timedelta(days=7)

occasional_expenses = [
    ("Marketing", "Social media ads", "Selling Expenses", 0.4, 200, 1500),
    ("Maintenance", "Equipment repair", "Operating Expenses", 0.2, 150, 2500),
    ("Services", "Pest control", "Operating Expenses", 0.15, 250, 450),
]

for month in month_starts(START_DATE, END_DATE):
    for category, subcategory, group, chance, low, high in occasional_expenses:
        if fake.random.random() < chance:
            competence = month + timedelta(days=fake.random_int(min=0, max=27))
            if competence > END_DATE:
                continue
            add_expense(competence, category, subcategory, group, make_supplier(),
                        random_amount(low, high),
                        fake.random_element(["PIX", "Credit Card", "Boleto"]))

# DAS: competence is the last day of the revenue month, paid on the 20th of the next month
if not REVENUE_FILE.exists():
    raise SystemExit(f"{REVENUE_FILE} not found: run revenue_data_gen.py first")

revenue = pd.read_csv(REVENUE_FILE, encoding="utf-8-sig", parse_dates=["sale_date"])
monthly_revenue = revenue.groupby(revenue["sale_date"].dt.to_period("M"))["sale_amount"].sum()
das_supplier = make_supplier()

for period, month_revenue in monthly_revenue.items():
    competence = period.end_time.date()
    if competence > END_DATE:
        continue  # the current month is not closed yet
    due_date = (competence + timedelta(days=1)).replace(day=20)
    add_expense(competence, "Taxes", "Simples Nacional (DAS)", "Deductions from Revenue",
                das_supplier, round(month_revenue * DAS_RATE, 2), "Boleto",
                (due_date - competence).days)

df = pd.DataFrame(rows).sort_values("competence_date").reset_index(drop=True)

RAW_DIR.mkdir(parents=True, exist_ok=True)
df.to_csv(RAW_DIR / "ExpenseData.csv", index=False, encoding="utf-8-sig")

print(df.head())
print(f"\nRows: {len(df)} | Missing amounts: {df['amount'].isna().sum()}")
print("\nTotal by statement group:")
print(df.groupby("statement_group")["amount"].sum().round(2).sort_values(ascending=False))