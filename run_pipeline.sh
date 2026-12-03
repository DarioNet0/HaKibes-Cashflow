#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"

step() { printf '\n==> %s\n' "$1"; }

if [[ ! -f .env ]]; then
    echo "error: .env not found. Copy .env.example to .env and fill in the passwords."
    exit 1
fi

set -a
source .env
set +a

step "Starting Postgres (Docker)"
docker compose up -d --build --wait

if [[ ! -d .venv ]]; then
    step "Creating the Python virtual environment"
    python3 -m venv .venv
    .venv/bin/pip install --quiet -r requirements.txt
fi
PYTHON="$ROOT/.venv/bin/python"
DBT="$ROOT/.venv/bin/dbt"

step "Generating fake data (data/raw)"
"$PYTHON" scripts/generate/revenue_data_gen.py > /dev/null
"$PYTHON" scripts/generate/expense_data_gen.py > /dev/null

step "Loading the bronze layer"
"$PYTHON" scripts/load/bronze_revenue_loader.py
"$PYTHON" scripts/load/bronze_expenses_loader.py

step "Building silver and gold with dbt"
cd cashflow_dbt
"$DBT" deps --quiet
"$DBT" build "$@"

step "Done. Gold tables are ready for Power BI."
