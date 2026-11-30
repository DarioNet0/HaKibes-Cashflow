with products as (

    select product from {{ref('stg_revenue')}}
    where product is not null

)

select
    {{ dbt_utils.generate_surrogate_key(['product'])}} as sk_product,
    product
from
    products

union

select
    '-1',
    'Unknown'
