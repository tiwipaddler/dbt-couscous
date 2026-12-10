-- path lists every ancestor, for example /country/district/chiefdom/facility,
-- so the district is always its second ID.
select
    id as org_unit_id,
    name as org_unit_name,
    level,
    nullif({{ dbt.split_part("path", "'/'", 3) }}, '') as district_id,
    path
from {{ source('dhis2', 'org_units') }}
