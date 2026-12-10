-- stored_by is left out: it holds the username of the person who entered each value.
select
    data_element as data_element_id,
    org_unit as org_unit_id,
    category_option_combo as category_option_combo_id,
    attribute_option_combo as attribute_option_combo_id,
    period,
    -- DHIS2 writes monthly periods as YYYYMM and yearly periods as YYYY.
    case length(period)
        when 6 then 'month'
        when 4 then 'year'
    end as period_type,
    cast(concat(
        substr(period, 1, 4),
        '-',
        coalesce(nullif(substr(period, 5, 2), ''), '01'),
        '-01'
    ) as date) as period_start,
    cast(substr(period, 1, 4) as {{ dbt.type_int() }}) as period_year,
    value as value_text,
    {{ dbt.safe_cast("value", api.Column.translate_type("numeric")) }} as value,
    loaded_at
from {{ source('dhis2', 'data_values') }}
