select distinct
    supplier_name,
    supplier_cnpj
from {{ ref('stg_expenses') }}
where
    supplier_cnpj is not null
    and supplier_name is not null
