{{
    config(
        materialized='incremental',
        incremental_strategy='merge',
        unique_key='sale_id'
    )
}}

with sales as (

    select
        sale_id,
        sale_date,
        customer_id,
        product,
        payment_method,
        quantity,
        unit_price,
        sale_amount
    from {{ ref('stg_revenue') }}

    {% if is_incremental() %}
    where sale_date >= (
        select max(sale_date) - interval '60 days'
        from {{ this }}
    )
    {% endif %}

)

select
    s.sale_id,
    s.sale_date,
    coalesce(dd.sk_date, -1)                as sk_sale_date,
    coalesce(dcu.sk_customer, '-1')         as sk_customer,
    coalesce(dp.sk_product, '-1')           as sk_product,
    coalesce(dpm.sk_payment_method, '-1')   as sk_payment_method,
    s.quantity,
    s.unit_price,
    s.sale_amount
from sales s
    left join {{ ref('dim_date') }} dd
        on dd.full_date = s.sale_date
    left join {{ ref('dim_customer') }} dcu
        on dcu.bk_customer_id = s.customer_id
        and s.sale_date >= dcu.valid_from
        and s.sale_date < dcu.valid_to
    left join {{ ref('dim_product') }} dp
        on dp.product = s.product
    left join {{ ref('dim_payment_method') }} dpm
        on dpm.payment_method = s.payment_method
