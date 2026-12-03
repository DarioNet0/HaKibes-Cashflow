#!/usr/bin/env bash
set -euo pipefail

if [[ -z "${POWERBI_READER_PASSWORD:-}" ]]; then
    echo "POWERBI_READER_PASSWORD not set: skipping the powerbi_reader role"
    exit 0
fi

psql -v ON_ERROR_STOP=1 -v pw="$POWERBI_READER_PASSWORD" \
     --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" <<'EOSQL'
create role powerbi_reader login password :'pw';
grant usage on schema gold to powerbi_reader;
EOSQL
