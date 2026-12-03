{{
    config(
        materialized='incremental',
        incremental_strategy='merge',
        unique_key='expense_id'
    )
}}

with expenses as (

    select
        expense_id,
        competence_date,
        payment_date,
        supplier_cnpj,
        category,
        subcategory,
        payment_method,
        status,
        amount
    from {{ ref('stg_expenses') }}

    {% if is_incremental() %}
    where competence_date >= (
        select max(competence_date) - interval '60 days'
        from {{ this }}
    )
    {% endif %}

)

select
    e.expense_id,
    e.competence_date,
    e.payment_date,
    coalesce(ddcd.sk_date, -1)              as sk_competence_date,
    -- open expenses have not left the cash yet, so they get the unknown date
    case
        when e.status = 'Paid' then coalesce(ddpd.sk_date, -1)
        else -1
    end                                     as sk_payment_date,
    coalesce(ds.sk_supplier, '-1')          as sk_supplier,
    coalesce(dc.sk_category, '-1')          as sk_category,
    coalesce(dpm.sk_payment_method, '-1')   as sk_payment_method,
    e.status                                as payment_status,
    e.amount
from expenses e
    left join {{ ref('dim_date') }} ddcd
        on ddcd.full_date = e.competence_date
    left join {{ ref('dim_date') }} ddpd
        on ddpd.full_date = e.payment_date
    left join {{ ref('dim_supplier') }} ds
        on ds.bk_supplier_cnpj = e.supplier_cnpj
        and e.competence_date >= ds.valid_from
        and e.competence_date < ds.valid_to
    left join {{ ref('dim_category') }} dc
        on dc.category = e.category
        and dc.subcategory = e.subcategory
    left join {{ ref('dim_payment_method') }} dpm
        on dpm.payment_method = e.payment_method
