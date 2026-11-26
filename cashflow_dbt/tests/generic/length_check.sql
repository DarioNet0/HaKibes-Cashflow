{% test length_check(model, column_name, target_length)%}

select {{ column_name }}
from {{ model }}
where length({{column_name}}) <> {{ target_length }}

{% endtest %}