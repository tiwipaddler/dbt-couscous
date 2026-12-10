{# Null rather than an error or a misleading zero when there is no denominator.
   The brackets matter: callers pass expressions such as "anc1_visits - anc4_visits". #}
{% macro safe_ratio(numerator, denominator, scale=1, decimals=4) -%}
    case
        when ({{ denominator }}) > 0
            then round(({{ numerator }}) * {{ scale }} / ({{ denominator }}), {{ decimals }})
    end
{%- endmacro %}
