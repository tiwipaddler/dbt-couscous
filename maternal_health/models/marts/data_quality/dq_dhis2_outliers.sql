-- Monthly values more than 3 standard deviations from the same facility's average
-- for that data element. Outliers are flagged, not removed: only the facility can
-- confirm whether a value is wrong.
with monthly as (
    select
        data_element_id,
        data_element_name,
        org_unit_id,
        org_unit_name,
        district_name,
        period_start,
        cast(value as {{ dbt.type_float() }}) as value
    from {{ ref('fct_dhis2_values') }}
    where period_type = 'month'
        and is_complete_period
),

with_stats as (
    select
        *,
        avg(value) over (partition by data_element_id, org_unit_id) as facility_mean,
        stddev_samp(value) over (partition by data_element_id, org_unit_id) as facility_sd,
        count(*) over (partition by data_element_id, org_unit_id) as months_reported
    from monthly
)

select
    data_element_id,
    data_element_name,
    org_unit_id,
    org_unit_name,
    district_name,
    period_start,
    value,
    round(facility_mean, 1) as facility_mean,
    round((value - facility_mean) / facility_sd, 2) as z_score
from with_stats
-- With fewer than 12 months there isn't enough history to judge what is unusual.
where months_reported >= 12
    and facility_sd > 0
    and abs((value - facility_mean) / facility_sd) > 3
