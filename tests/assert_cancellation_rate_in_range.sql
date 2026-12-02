select * from {{ ref('mart_daily_revenue') }}
where cancellation_rate < 0 or cancellation_rate > 1
