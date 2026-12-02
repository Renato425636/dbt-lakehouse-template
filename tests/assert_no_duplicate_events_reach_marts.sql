-- Raw events contain duplicates; no order may be counted twice in the mart.
select order_date, state, orders
from {{ ref('mart_daily_revenue') }} m
where orders > (
    select count(distinct order_id)
    from {{ ref('fct_orders') }} f
    join {{ ref('dim_customers') }} c using (customer_id)
    where f.order_date = m.order_date and c.state = m.state
)
