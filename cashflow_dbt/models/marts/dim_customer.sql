with customers as (

    select
        customer_id,
        customer_type,
        document,
        email,
        street,
        street_number,
        neighborhood,
        zip_code,
        city,
        state,
        dbt_valid_from,
        dbt_valid_to
    from {{ ref('snp_customers') }}
    where
        customer_id is not null
        and document is not null

)

select
    {{ dbt_utils.generate_surrogate_key(['customer_id', 'dbt_valid_from']) }} as sk_customer,
    customer_id as bk_customer_id,
    customer_type,
    document,
    email,
    street,
    street_number,
    neighborhood,
    zip_code,
    city,
    state,
    dbt_valid_from as valid_from,
    dbt_valid_to as valid_to

from
    customers

union

select
    '-1',
    '-1',
    'Unknown',
    'Unknown',
    'Unknown',
    'Unknown',
    '-1',
    'Unknown',
    '-1',
    'Unknown',
    'XX',
    cast('1900-01-01' as timestamp),
    cast('9999-12-31' as timestamp)
