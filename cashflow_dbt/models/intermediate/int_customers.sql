select distinct
    customer_id,
    customer_type,
    document,
    email,
    street,
    street_number,
    neighborhood,
    zip_code,
    city,
    state
from {{ref('stg_revenue')}}
where
    customer_id is not null
    and document is not null
