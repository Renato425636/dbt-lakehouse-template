-- Latest state per order plus the timestamps of key transitions.
with events as (
    select * from {{ ref('stg_order_events') }}
)

select
    order_id,
    any_value(customer_id) as customer_id,
    arg_max(status, event_at) as status,
    min(event_at) as created_at,
    min(case when status = 'paid' then event_at end) as paid_at,
    min(case when status = 'delivered' then event_at end) as delivered_at,
    min(case when status = 'cancelled' then event_at end) as cancelled_at,
    max(event_at) as last_event_at
from events
group by order_id
