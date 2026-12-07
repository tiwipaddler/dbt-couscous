select
    cast({{ dbt.date_trunc("month", "ordered_at") }} as date) as order_month,
    count(*) as order_count,
    count(distinct customer_id) as customer_count,
    sum(revenue) as revenue
from {{ ref('fct_orders') }}
group by 1
