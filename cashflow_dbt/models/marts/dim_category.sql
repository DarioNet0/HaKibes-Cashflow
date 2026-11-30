with categories as (
    select
        category,
        subcategory,
        statement_group
    from {{ ref('stg_expenses') }}
)

select
    {{ dbt_utils.generate_surrogate_key(['category', 'subcategory']) }} as sk_category,
    category,
    subcategory,
    statement_group,
    case statement_group
        when 'Deductions from Revenue' then 1
        when 'Cost of Goods Sold' then 2
        when 'Selling Expenses' then 3
        when 'Administrative Expenses' then 4
        when 'Operating Expenses' then 5
        else 98
    end as statement_order
from
    categories
where
    category is not null
    and subcategory is not null
    and statement_group is not null

union

select
    '-1',
    'Unknown',
    'Unknown',
    'Unknown',
    99
