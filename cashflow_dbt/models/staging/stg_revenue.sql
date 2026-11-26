with source as (
    select * from {{ source('bronze', 'revenue') }}
),
renamed as (
    select
        sale_id,
        cast(sale_date as date) as sale_date,
        customer_id,
        customer_type,
        customer_name,
        regexp_replace(document, '[^0-9a-zA-Z]', '', 'g') as document,
        email,
        split_part(address, ', ', 1)                                       as street,
        (regexp_match(address, '^[^,]+, (\d+), '))[1]                      as street_number,
        (regexp_match(address, ', ([^,]+), \d{5}-?\d{3} '))[1]             as neighborhood,
        replace((regexp_match(address, '(\d{5}-?\d{3})'))[1], '-', '')     as zip_code,
        (regexp_match(address, '\d{5}-?\d{3} (.+) / [A-Z]{2}$'))[1]        as city,
        (regexp_match(address, '/ ([A-Z]{2})$'))[1]                        as state,
        product,
        cast(unit_price as numeric(9,2))  as unit_price,
        cast(quantity as int) as quantity,
        payment_method,
        cast(sale_amount as numeric(9,2)) as sale_amount,
        regexp_replace(phone, '[^0-9]', '', 'g') as phone_digits,
        case
            when phone ~ '^\d{4} \d{3} \d{4}$' then 'service'
            else 'regular'
        end as phone_type,
        case
            when phone ~ '^\d{4} \d{3} \d{4}$' then null
            else left(right(regexp_replace(phone, '[^0-9]', '', 'g'), 10), 2)
        end as area_code
    from source
)

select * from renamed