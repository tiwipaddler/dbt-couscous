-- Only delivered items can be returned, so items still processing, in transit or
-- cancelled are left out of the denominator rather than counted as kept.
with delivered_items as (
    select
        cast({{ dbt.date_trunc("month", "ordered_at") }} as date) as order_month,
        item_status
    from {{ ref('base_thelook__order_items') }}
    where item_status in ('complete', 'returned')
)

select
    order_month,
    sum(case when item_status = 'returned' then 1 else 0 end) as returned_items,
    count(*) as delivered_items,
    round(sum(case when item_status = 'returned' then 1 else 0 end) / count(*), 4) as return_rate
from delivered_items
group by order_month
