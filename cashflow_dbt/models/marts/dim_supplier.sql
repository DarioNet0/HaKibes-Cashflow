with suppliers as (

    select
        supplier_name,
        supplier_cnpj,
        dbt_valid_from,
        dbt_valid_to,
        -- the first version must cover expenses made before the first snapshot ran
        row_number() over (
            partition by supplier_cnpj
            order by dbt_valid_from
        ) as version_number
    from {{ ref('snp_suppliers') }}

)

select
    {{ dbt_utils.generate_surrogate_key(['supplier_cnpj', 'dbt_valid_from']) }} as sk_supplier,
    supplier_name,
    supplier_cnpj as bk_supplier_cnpj,
    case
        when version_number = 1 then cast('1900-01-01' as timestamp)
        else dbt_valid_from
    end as valid_from,
    dbt_valid_to as valid_to

from suppliers

union all

select
    '-1',
    'Unknown',
    '-1',
    cast('1900-01-01' as timestamp),
    cast('9999-12-31' as timestamp)
