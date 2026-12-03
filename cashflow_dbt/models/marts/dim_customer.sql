with customers as (

    select
        customer_id,
        customer_type,
        customer_name,
        document,
        email,
        phone_digits,
        phone_type,
        area_code,
        street,
        street_number,
        neighborhood,
        zip_code,
        city,
        state,
        dbt_valid_from,
        dbt_valid_to,
        -- the first version must cover sales made before the first snapshot ran
        row_number() over (
            partition by customer_id
            order by dbt_valid_from
        ) as version_number
    from {{ ref('snp_customers') }}
    where
        customer_id is not null
        and document is not null

)

select
    {{ dbt_utils.generate_surrogate_key(['customer_id', 'dbt_valid_from']) }} as sk_customer,
    customer_id as bk_customer_id,
    customer_type,
    customer_name,
    document,
    email,
    phone_digits,
    phone_type,
    area_code,
    street,
    street_number,
    neighborhood,
    zip_code,
    city,
    state,
    case
        when version_number = 1 then cast('1900-01-01' as timestamp)
        else dbt_valid_from
    end as valid_from,
    dbt_valid_to as valid_to

from
    customers

union all

select
    '-1',
    '-1',
    'Unknown',
    'Unknown',
    'Unknown',
    'Unknown',
    null,
    'Unknown',
    null,
    'Unknown',
    '-1',
    'Unknown',
    '-1',
    'Unknown',
    'XX',
    cast('1900-01-01' as timestamp),
    cast('9999-12-31' as timestamp)
