-- Reported by district and year, not facility and month: still births are rare,
-- so smaller groups give unstable rates and counts small enough to identify someone.
with yearly as (
    select
        district_id,
        district_name,
        period_year,
        sum(case when data_element_id = 'gQNFkFkObU8' then value end) as live_births,
        sum(case when data_element_id = 'HZSdnO5fCUc' then value end) as still_births
    from {{ ref('fct_dhis2_values') }}
    where district_id is not null
    group by district_id, district_name, period_year
)

select
    district_id,
    district_name,
    period_year,
    period_year < extract(year from current_date) as is_complete_year,
    live_births,
    still_births,
    {{ safe_ratio("still_births", "live_births + still_births", scale=1000, decimals=1) }}
        as stillbirth_rate
from yearly
