with payment_methods as (

    select payment_method from {{ ref('stg_revenue')}}
    where payment_method is not null

    union

    select payment_method from {{ ref('stg_expenses')}}
    where payment_method is not null

)

select
    {{ dbt_utils.generate_surrogate_key(['payment_method']) }} as sk_payment_method,
    payment_method
from
    payment_methods

union

select
    '-1',
    'Unknown'