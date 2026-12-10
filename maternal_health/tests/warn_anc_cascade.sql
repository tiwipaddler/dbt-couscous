-- Over a whole year, a district shouldn't record more fourth visits than first
-- visits. Single facilities can, when mothers move to a bigger facility later in
-- pregnancy, so this is checked by district.
{{ config(severity='warn') }}

select
    district_name,
    period_year,
    anc1_visits,
    anc4_visits
from {{ ref('anc_district_yearly') }}
where is_complete_year
    and anc4_visits > anc1_visits
