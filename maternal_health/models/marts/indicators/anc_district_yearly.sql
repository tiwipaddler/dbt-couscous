with yearly as (
    select
        district_id,
        district_name,
        period_year,
        sum(case when data_element_id = 'fbfJHSPpUQD' then value end) as anc1_visits,
        sum(case when data_element_id = 'cYeuwXTCPkU' then value end) as anc2_visits,
        sum(case when data_element_id = 'Jtf34kNZhzP' then value end) as anc3_visits,
        sum(case when data_element_id = 'hfdmMSPBgLG' then value end) as anc4_visits,
        sum(case when data_element_id = 'h0xKKjijTdI' then value end) as expected_pregnancies,
        sum(case when data_element_id = 'ybzlGLjWwnK' then value end) as llitn_at_anc1,
        sum(case when data_element_id = 'rbkr8PL0rwM' then value end) as iron_folate_at_anc3
    from {{ ref('fct_dhis2_values') }}
    where district_id is not null
    group by district_id, district_name, period_year
)

select
    district_id,
    district_name,
    period_year,
    period_year < extract(year from current_date) as is_complete_year,
    anc1_visits,
    anc2_visits,
    anc3_visits,
    anc4_visits,
    expected_pregnancies,
    llitn_at_anc1,
    iron_folate_at_anc3,
    {{ safe_ratio("anc1_visits", "expected_pregnancies") }} as anc1_coverage,
    {{ safe_ratio("anc4_visits", "expected_pregnancies") }} as anc4_coverage,
    {{ safe_ratio("anc1_visits - anc4_visits", "anc1_visits") }} as anc_dropout_rate,
    {{ safe_ratio("llitn_at_anc1", "anc1_visits") }} as llitn_at_anc1_rate,
    {{ safe_ratio("iron_folate_at_anc3", "anc3_visits") }} as iron_folate_at_anc3_rate
from yearly
