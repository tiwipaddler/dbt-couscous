select
    id as product_id,
    name as product_name,
    brand,
    category,
    department,
    round(cast(cost as numeric), 2) as cost,
    round(cast(retail_price as numeric), 2) as retail_price
from {{ source('thelook', 'products') }}
