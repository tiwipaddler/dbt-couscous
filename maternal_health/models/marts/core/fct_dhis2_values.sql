with valid_values as (
    select
        data_values.data_element_id,
        data_elements.data_element_name,
        data_values.org_unit_id,
        data_values.period_type,
        data_values.period_start,
        data_values.period_year,
        data_values.value
    from {{ ref('base_dhis2__data_values') }} as data_values
    inner join {{ ref('base_dhis2__data_elements') }} as data_elements
        on data_values.data_element_id = data_elements.data_element_id
    inner join {{ ref('base_dhis2__category_option_combos') }} as categories
        on data_values.category_option_combo_id = categories.category_option_combo_id
    -- A value only counts under the category set its data element is reported in.
    -- The rest are listed in dq_dhis2_invalid_category_values.
    where categories.category_combo_id = data_elements.category_combo_id
        and data_values.value is not null
),

-- Adds up the categories, such as Fixed and Outreach, into one figure.
totals as (
    select
        data_element_id,
        data_element_name,
        org_unit_id,
        period_type,
        period_start,
        period_year,
        sum(value) as value
    from valid_values
    group by
        data_element_id,
        data_element_name,
        org_unit_id,
        period_type,
        period_start,
        period_year
)

select
    totals.data_element_id,
    totals.data_element_name,
    totals.org_unit_id,
    org_units.org_unit_name,
    org_units.level as org_unit_level,
    org_units.district_id,
    districts.org_unit_name as district_name,
    totals.period_type,
    totals.period_start,
    totals.period_year,
    totals.value,
    -- The current month or year is still being reported, so it isn't compared with full ones.
    cast(
        case totals.period_type
            when 'month' then {{ dbt.dateadd("month", 1, "totals.period_start") }}
            when 'year' then {{ dbt.dateadd("year", 1, "totals.period_start") }}
        end as date
    ) <= current_date as is_complete_period
from totals
inner join {{ ref('base_dhis2__org_units') }} as org_units
    on totals.org_unit_id = org_units.org_unit_id
left join {{ ref('base_dhis2__org_units') }} as districts
    on org_units.district_id = districts.org_unit_id
