-- Names, emails and street addresses are left out: no model needs them.
select
    id as customer_id,
    age,
    gender,
    city,
    country,
    traffic_source,
    created_at as signed_up_at
from {{ source('thelook', 'users') }}
