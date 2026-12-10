select
    id as category_option_combo_id,
    name as category_option_combo_name,
    category_combo_id,
    category_combo_name
from {{ source('dhis2', 'category_option_combos') }}
