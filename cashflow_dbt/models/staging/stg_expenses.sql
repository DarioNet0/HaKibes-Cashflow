with source as (
    select * from {{ source('bronze', 'expenses') }}
),

renamed as (

select
    expense_id,
    cast(competence_date as date) as competence_date,
    cast(payment_date as date)    as payment_date,
    category,
    subcategory,
    statement_group,
    supplier_name,
    regexp_replace(supplier_cnpj, '[^0-9a-zA-Z]', '', 'g') as supplier_cnpj,
    payment_method,
    cast(amount as numeric(9,2)) as amount,
    status
from source

)

select * from renamed