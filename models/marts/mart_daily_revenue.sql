-- Daily revenue by state. The metric definitions live here, once, so every
-- dashboard computes GMV and cancellation rate the same way.
select
    f.order_date,
    c.state,
    count(*) as orders,
    count(*) filter (where f.status = 'cancelled') as cancelled_orders,
    round(count(*) filter (where f.status = 'cancelled') / count(*), 4) as cancellation_rate,
    sum(f.gross_brl)::decimal(14, 2) as gmv_brl,
    sum(f.net_brl)::decimal(14, 2) as net_revenue_brl
from {{ ref('fct_orders') }} f
join {{ ref('dim_customers') }} c using (customer_id)
group by f.order_date, c.state
