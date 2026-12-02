-- One row per distinct event. Duplicates from at-least-once delivery are removed
-- and status values are normalised to lowercase.
with source as (
    select * from {{ source('raw', 'raw_order_events') }}
),

deduplicated as (
    select *
    from source
    qualify row_number() over (partition by event_id order by ingested_at) = 1
)

select
    event_id,
    order_id,
    customer_id,
    lower(trim(status)) as status,
    cast(event_ts as timestamp) as event_at,
    cast(ingested_at as timestamp) as ingested_at
from deduplicated
