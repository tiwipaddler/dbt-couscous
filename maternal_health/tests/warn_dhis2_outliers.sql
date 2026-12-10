-- A warning, not an error: an outlier may be a real event, so it is reported for
-- follow-up instead of stopping the build.
{{ config(severity='warn') }}

select *
from {{ ref('dq_dhis2_outliers') }}
