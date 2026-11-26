{% test not_before(model, column_name, compare_to) %}

select
    {{ column_name }},
    {{ compare_to }}
from {{ model }}
where {{ column_name }} < {{ compare_to }}

{% endtest %}