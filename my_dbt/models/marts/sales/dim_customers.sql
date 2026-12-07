with customer_orders as (
    select
        customer_id,
        min(ordered_at) as first_order_at,
        max(ordered_at) as last_order_at,
        count(*) as order_count,
        sum(revenue) as lifetime_revenue
    from {{ ref('fct_orders') }}
    group by customer_id
)

select
    customers.customer_id,
    customers.age,
    customers.gender,
    customers.city,
    customers.country,
    customers.traffic_source,
    customers.signed_up_at,
    customer_orders.first_order_at,
    customer_orders.last_order_at,
    coalesce(customer_orders.order_count, 0) as order_count,
    coalesce(customer_orders.lifetime_revenue, 0) as lifetime_revenue,
    coalesce(customer_orders.order_count, 0) > 1 as is_repeat_customer
from {{ ref('base_thelook__customers') }} as customers
left join customer_orders
    on customers.customer_id = customer_orders.customer_id
