-- Returns the months where the indicator breaks its own definition. Any row fails the test.
select
    order_month,
    returned_items,
    delivered_items,
    return_rate
from {{ ref('monthly_return_rate') }}
where returned_items > delivered_items
    or delivered_items = 0
    or return_rate < 0
    or return_rate > 1
