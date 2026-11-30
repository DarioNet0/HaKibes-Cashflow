with suppliers as (

    select
        supplier_name,
        supplier_cnpj,
        dbt_valid_from,
        dbt_valid_to
    from {{ ref('snp_suppliers') }}

)

select
    {{ dbt_utils.generate_surrogate_key(['supplier_cnpj', 'dbt_valid_from']) }} as sk_supplier,
    supplier_name,
    supplier_cnpj as bk_supplier_cnpj,
    dbt_valid_from as valid_from,
    dbt_valid_to as valid_to

from suppliers

union

select
    '-1',
    'Unknown',
    '-1',
    cast('1900-01-01' as timestamp),
    cast('9999-12-31' as timestamp)
