{{
  config(
    materialized='incremental',
    unique_key='order_id',
    incremental_strategy='delete+insert',
    on_schema_change='fail'
  )
}}

-- Incremental: on each run, re-process orders whose last event falls inside the
-- late-arrival lookback window, so late and corrected events update the row
-- instead of being lost. Idempotent: re-running the same window gives the same table.
with state as (
    select * from {{ ref('int_order_state') }}
    {% if is_incremental() %}
    where last_event_at >= (
        select max(last_event_at) - interval '{{ var("late_arrival_lookback_days") }} days' from {{ this }}
    )
    {% endif %}
),

amounts as (
    select * from {{ ref('int_order_amounts') }}
)

select
    s.order_id,
    s.customer_id,
    s.status,
    cast(s.created_at as date) as order_date,
    s.created_at,
    s.paid_at,
    s.delivered_at,
    s.cancelled_at,
    s.last_event_at,
    coalesce(a.item_lines, 0) as item_lines,
    coalesce(a.units, 0) as units,
    coalesce(a.gross_brl, 0)::decimal(12, 2) as gross_brl,
    case when s.status = 'cancelled' then 0 else coalesce(a.gross_brl, 0) end::decimal(12, 2) as net_brl,
    date_diff('hour', s.created_at, s.delivered_at) as hours_to_deliver
from state s
left join amounts a using (order_id)
