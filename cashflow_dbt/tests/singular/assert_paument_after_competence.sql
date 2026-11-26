select *
from {{ ref('stg_expenses') }}
where payment_date < competence_date