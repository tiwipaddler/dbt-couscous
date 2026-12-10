-- A warning, not an error: invalid values are already excluded from the indicators,
-- but each one needs following up with the facility that entered it.
{{ config(severity='warn') }}

select *
from {{ ref('dq_dhis2_invalid_category_values') }}
