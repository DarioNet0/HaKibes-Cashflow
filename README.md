# HaKibes Cashflow — Cash Flow Dashboard & Simplified Income Statement

An end-to-end **analytics engineering** project for **HaKibes**, a fictional Brazilian snack shop (kibes, bolinhos and salgados). Synthetic sales and expense data is generated with Python, loaded into a **Postgres medallion architecture** (bronze → silver → gold), modeled with **dbt** into a **Kimball star schema**, and analyzed in a **Power BI** report with three pages: Overview, Cash Flow and DRE (Brazilian income statement).

![Overview page](docs/images/overview.png)

> 📄 [Full report as PDF](docs/hakibes-cashflow.pdf) · 📦 [Download the .pbix](https://github.com/DarioNet0/HaKibes-Cashflow/releases)

---

## Table of Contents

- [Business Context](#business-context)
- [Key Results](#key-results)
- [Architecture](#architecture)
- [Tech Stack](#tech-stack)
- [Repository Structure](#repository-structure)
- [Data Source](#data-source)
- [Medallion Layers](#medallion-layers)
- [Dimensional Model](#dimensional-model)
- [dbt Project](#dbt-project)
- [Power BI Report](#power-bi-report)
- [How to Run](#how-to-run)
- [Known Limitations & Next Steps](#known-limitations--next-steps)

---

## Business Context

A small food business usually looks at one number: how much money is in the bank. But **profit and cash are not the same thing**. An expense belongs to the month it was incurred (its *competence*), even if it is paid weeks later.

This project separates the two views:

- **DRE (income statement), competence basis:** did the business make a profit, and where does the revenue go?
- **Cash flow, payment basis:** when did the money actually move, and how long does the business take to pay its suppliers?

Questions the report answers:

- Is the business making money, and is it growing compared to last year?
- Which products sell the most, by quantity and by revenue? Is revenue more B2B or B2C?
- How did the cash balance change month by month? How many days does it take to pay a supplier?
- Which supplier does the business depend on the most?
- Are margins improving, and which expense group weighs the most on revenue?

---

## Key Results

| Year | Gross revenue | Net income | Net margin |
|---|---|---|---|
| 2023 | R$ 438.6K | R$ 57.2K | 13.0% |
| 2024 | R$ 477.5K | R$ 68.6K | 14.4% |
| 2025 | R$ 552.0K | R$ 115.8K | 21.0% |
| 2026 (until Dec 3) | R$ 555.0K | R$ 122.1K | 22.0% |

- **Margins are improving:** sales grow about 10% a year while rent, payroll and other fixed costs only follow inflation (5%), so the net margin went from **13% to 22%**.
- **Operating expenses and the cost of goods sold** each take about 35–40% of gross revenue. Operating expenses were the heaviest group until 2025, and COGS took the lead in 2026 as fixed costs got diluted.
- **B2C drives the business:** individuals bring **80%** of revenue, and the average ticket is **R$ 90.20**.
- **Bolinho de bacalhau** is the top product by revenue, even though every product sells a similar quantity, because it has the highest price.
- The shop takes **10 days on average** to pay a supplier, and a single supplier holds **28.5%** of the cash outflow.

> These numbers come from synthetic data (see [Data Source](#data-source)). They show how the model behaves, not a real business.

---

## Architecture

```mermaid
flowchart LR
    A[Python + Faker<br/>generators] -->|CSV| B[data/raw]
    B -->|Python loaders<br/>psycopg| C[(bronze<br/>raw tables)]
    C -->|dbt views| D[(silver<br/>staging + intermediate)]
    D -->|dbt snapshots<br/>SCD Type 2| S[(snapshots)]
    D -->|dbt tables| E[(gold<br/>star schema)]
    S --> E
    E -->|Import mode<br/>read-only role| F[Power BI<br/>3-page report]
```

| Layer | Postgres schema | Built by | Purpose |
|---|---|---|---|
| Raw | `data/raw/*.csv` | `scripts/generate` | Synthetic sales and expenses |
| Bronze | `bronze` | `scripts/load` | 1:1 copy of the CSVs, truncated and reloaded on every run |
| Silver | `silver` | dbt (views) | Typed, cleaned and parsed data; customer and supplier lists |
| Snapshots | `snapshots` | dbt snapshots | History of customers and suppliers (SCD Type 2) |
| Gold | `gold` | dbt (tables) | Star schema consumed by Power BI |

---

## Tech Stack

- **Python 3.14**: Faker and pandas for the data generators, psycopg 3 for the loaders
- **PostgreSQL 18** in **Docker Compose**
- **dbt-core 1.12** with **dbt-postgres** and **dbt_utils**: models, tests, snapshots and docs
- **Power BI Desktop**, saved as **PBIP** so the report and semantic model are versioned as text
- **SQLFluff**: SQL linting (lowercase style)
- **dbdiagram.io**: star schema diagram

---

## Repository Structure

```
HaKibes-Cashflow/
├── run_pipeline.sh                  # One command: Postgres → generate → load → dbt build
├── docker-compose.yaml              # Postgres 18 container (cashflow-db, port 5433)
├── db/
│   ├── Dockerfile
│   └── init/                        # Runs on the first start of the container
│       ├── 01_schema.sql            # bronze, silver and gold schemas
│       ├── 02_bronze_tables.sql     # Raw landing tables
│       └── 03_powerbi_reader.sh     # Read-only role for Power BI
├── scripts/
│   ├── generate/                    # Synthetic data generators (revenue first, then expenses)
│   ├── load/                        # CSV → bronze loaders (truncate + insert, one transaction)
│   └── test_database_connection.py
├── cashflow_dbt/
│   ├── models/
│   │   ├── staging/                 # stg_expenses, stg_revenue (silver, views)
│   │   ├── intermediate/            # int_customers, int_suppliers (snapshot inputs)
│   │   └── marts/                   # Dimensions and facts (gold, tables)
│   ├── snapshots/                   # snp_customers, snp_suppliers (SCD Type 2)
│   ├── tests/generic/               # Custom tests: not_negative, not_before, length_check
│   └── macros/                      # generate_schema_name (marts land in gold, not silver_gold)
├── powerbi/                         # PBIP: report + semantic model as text files
├── docs/
│   ├── star_schema.dbml             # Star schema source (dbdiagram.io)
│   ├── hakibes-cashflow.pdf         # Report export
│   └── images/                      # Screenshots and the star schema diagram
├── .env.example
└── requirements.txt
```

---

## Data Source

The data is **synthetic**, created by two Python scripts with a fixed seed, so every run produces the same history (from 2023-01-01 until the day it runs).

| Script | Output | What it simulates |
|---|---|---|
| `revenue_data_gen.py` | `RevenueData.csv` | 8–16 sales a day, 30% more on weekends, volume growing 10% a year. 300 customers (80% individuals, 20% companies), 95% retail and 5% wholesale sales, 6 products, 5 payment methods. |
| `expense_data_gen.py` | `ExpenseData.csv` | Monthly fixed costs (rent, payroll, utilities, accounting) with 5% yearly inflation; weekly raw material purchases paid in 0, 14 or 28 days; occasional marketing, repairs and pest control; and the **Simples Nacional (DAS)** tax at 6% of each month's revenue. |

Run the revenue generator first: the expense generator reads `RevenueData.csv` to calculate the tax.

The addresses and phone numbers come in free-text Brazilian formats, so the silver layer parses them with regular expressions (street, number, neighborhood, CEP, city and state; phone digits, type and area code).

---

## Medallion Layers

**Bronze** keeps the CSVs as they are. The loaders truncate and insert in **one transaction**, so a failed load never leaves a table half-empty.

**Silver** (dbt views):
- `stg_expenses` / `stg_revenue`: casts types, cleans CNPJ/CPF, and parses addresses and phone numbers.
- `int_customers` / `int_suppliers`: one row per customer/supplier, used as snapshot input.

**Gold** (dbt tables): the star schema below.

---

## Dimensional Model

![Star Schema](docs/images/star_schema.png)

Two fact tables share the conformed `dim_payment_method` and the role-playing `dim_date`.

### Fact tables

| Fact | Grain | Measures | Dimensions |
|---|---|---|---|
| `fact_revenue` | One row per **sale** | `sale_amount`, `quantity`, `unit_price` (non-additive) | Date, Customer, Product, Payment Method |
| `fact_expenses` | One row per **expense** | `amount` | Competence Date, Payment Date, Supplier, Category, Payment Method |

### Dimension tables

| Dimension | Business key | Notes |
|---|---|---|
| `dim_date` | `full_date` | 2023–2030 calendar, `yyyymmdd` integer key. Used twice by `fact_expenses` (competence and payment). |
| `dim_customer` | `customer_id` | **SCD Type 2** from `snp_customers` |
| `dim_supplier` | `supplier_cnpj` | **SCD Type 2** from `snp_suppliers` |
| `dim_product` | `product` | SCD Type 1. The source has no product id, so the key is a hash of the name. |
| `dim_category` | `category` + `subcategory` | Holds the DRE line (`statement_group`) and its order (`statement_order`) |
| `dim_payment_method` | `payment_method` | Conformed: shared by both facts |

Design decisions:
- **Surrogate keys** are md5 hashes (`dbt_utils.generate_surrogate_key`). Every dimension has an **unknown member** (`-1`), so facts never lose rows on a failed lookup.
- **SCD Type 2 joins use the validity range:** a fact row gets the customer/supplier version that was valid on its date. The first version of each key starts in 1900, so history loaded before the first snapshot still finds its version.
- **Open expenses** (not paid yet) get `sk_payment_date = -1`, so they appear in the DRE but not in the cash flow.
- **Revenue is cash basis:** a sale counts as revenue on the day the money is received, so `fact_revenue` has a single date. Only expenses have separate competence and payment dates.

---

## dbt Project

| Feature | Where |
|---|---|
| Sources and staging views | `models/staging` |
| **Custom generic tests** (`not_negative`, `not_before`, `length_check`) | `tests/generic` |
| Built-in tests: `unique`, `not_null`, `accepted_values`, `relationships` (every fact key against its dimension) | `_staging.yml`, `_intermediates.yml`, `_marts.yml` |
| **Snapshots** (check strategy, all columns) | `snapshots/` |
| **Incremental facts** (`merge` on the business key, 60-day lookback) | `fact_revenue`, `fact_expenses` |
| **Custom schema macro**: marts build in `gold` instead of `silver_gold` | `macros/generate_schema_name.sql` |
| **Grants**: every gold table gets `select` for `powerbi_reader` | `dbt_project.yml` |

Generate and browse the documentation and lineage graph:

```bash
cd cashflow_dbt
dbt docs generate
dbt docs serve
```

---

## Power BI Report

The report connects to the gold schema in **Import mode** with the read-only `powerbi_reader` role. It is saved as **PBIP**, so measures, relationships and visuals are versioned as text in `powerbi/`.

| Page | Date basis | Answers |
|---|---|---|
| **Overview** | Competence | Revenue, expenses, net result and margin, YTD growth vs last year, average ticket, top products by revenue and quantity, B2B vs B2C |
| **Cash Flow** | Payment | Cash outflow, net cash flow, monthly inflow/outflow with cumulative balance, average days to pay, payment methods, supplier dependency |
| **DRE** | Competence | Income statement matrix with vertical analysis (% of gross revenue), waterfall from revenue to net income, gross and net margin by month |

**Two dates, one calendar:** `fact_expenses` has an **active** relationship to `dim_date` on the competence date and an **inactive** one on the payment date. Cash flow measures switch to the payment date with `USERELATIONSHIP`. All 28 measures live in a `_Measures` table.

| Cash Flow | DRE |
|---|---|
| ![Cash Flow page](docs/images/cashflow.png) | ![DRE page](docs/images/dre.png) |

> Power BI Desktop runs only on Windows. During development it ran in a Windows VM (KVM) on the Linux host and connected to Postgres through the VM's virtual network.

---

## How to Run

### Prerequisites

- Linux (or WSL) with **Docker** and the Compose plugin
- **Python 3.12+**
- **Power BI Desktop** (Windows), only for the report

### Steps

1. **Clone the repository and create your `.env`.**
   ```bash
   git clone https://github.com/DarioNet0/HaKibes-Cashflow.git
   cd HaKibes-Cashflow
   cp .env.example .env
   ```
   Fill in `POSTGRES_USER`, `POSTGRES_PASSWORD` and `POWERBI_READER_PASSWORD`. Use letters and digits only: the pipeline loads `.env` with `source`, and the shell would expand characters like `$`.

2. **Run the pipeline.**
   ```bash
   ./run_pipeline.sh
   ```
   It starts Postgres (the init scripts create the schemas, bronze tables and the `powerbi_reader` role on the first start), creates the virtual environment if needed, generates the data, loads bronze and runs `dbt build` (models, snapshots and tests). Extra arguments go to `dbt build`, for example `./run_pipeline.sh --full-refresh`.

3. **Open the report.** Open `powerbi/hakibes-cashflow.pbip` in Power BI Desktop, point the Postgres source to your host (port `5433`, database from `.env`), sign in as `powerbi_reader` and refresh. Or download the `.pbix` from the [Releases](https://github.com/DarioNet0/HaKibes-Cashflow/releases) page.

---

## Known Limitations & Next Steps

| Limitation | Next step |
|---|---|
| Bronze is truncated and reloaded, so deleted source rows are not tracked and the full history is regenerated on every run | Append-only bronze with a `loaded_at` column |
| The incremental facts only reprocess the last 60 days | Fine for this data (payment terms are at most 28 days); a real source would need a change-data column |
| Revenue is cash basis: there are no receivables or card settlement dates | Add a receipt date to sales (for example, credit card settlement in 30 days) |
| One product per sale | Split into sale header and sale items |
| `run_pipeline.sh` is the only orchestration | An orchestrator (Airflow or Dagster) with scheduling and alerts |
| Synthetic data | Connect to a real POS or ERP export |

## Author

**Neto** — Data Scientist working with the Microsoft BI stack (SQL Server, SSIS, SSAS, Power BI), moving toward data engineering.
