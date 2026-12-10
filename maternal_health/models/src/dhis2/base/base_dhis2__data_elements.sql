select
    id as data_element_id,
    name as data_element_name,
    category_combo_id,
    category_combo_name
from {{ source('dhis2', 'data_elements') }}
