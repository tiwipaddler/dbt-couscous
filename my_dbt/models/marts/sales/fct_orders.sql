with order_totals as (
    select
        order_id,
        count(*) as item_count,
        -- Cancelled and returned items earn nothing, even when the rest of the order went through.
        sum(
            case
                when item_status in ('cancelled', 'returned') then 0
                else sale_price
            end
        ) as revenue
    from {{ ref('base_thelook__order_items') }}
    group by order_id
)

select
    orders.order_id,
    orders.customer_id,
    orders.order_status,
    orders.ordered_at,
    orders.delivered_at,
    coalesce(order_totals.item_count, 0) as item_count,
    coalesce(order_totals.revenue, 0) as revenue
from {{ ref('base_thelook__orders') }} as orders
left join order_totals
    on orders.order_id = order_totals.order_id
