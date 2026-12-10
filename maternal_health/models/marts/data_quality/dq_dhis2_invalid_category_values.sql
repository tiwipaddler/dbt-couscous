-- Values reported under a category set that doesn't belong to their data element,
-- such as antenatal visits recorded as "Under 5 years". They are left out of every
-- indicator and kept here so they can be followed up with the facility.
select
    data_values.data_element_id,
    data_elements.data_element_name,
    data_values.org_unit_id,
    org_units.org_unit_name,
    data_values.period,
    data_values.category_option_combo_id,
    categories.category_option_combo_name,
    categories.category_combo_name as reported_category_set,
    data_elements.category_combo_name as expected_category_set,
    data_values.value_text
from {{ ref('base_dhis2__data_values') }} as data_values
inner join {{ ref('base_dhis2__data_elements') }} as data_elements
    on data_values.data_element_id = data_elements.data_element_id
left join {{ ref('base_dhis2__category_option_combos') }} as categories
    on data_values.category_option_combo_id = categories.category_option_combo_id
left join {{ ref('base_dhis2__org_units') }} as org_units
    on data_values.org_unit_id = org_units.org_unit_id
where categories.category_combo_id is null
    or categories.category_combo_id != data_elements.category_combo_id
