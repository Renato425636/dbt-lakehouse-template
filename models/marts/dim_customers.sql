with customers as (
    select * from {{ ref('stg_customers') }}
),

orders as (
    select
        customer_id,
        min(order_date) as first_order_date,
        max(order_date) as last_order_date,
        count(*) filter (where status != 'cancelled') as orders,
        sum(net_brl) as lifetime_net_brl
    from {{ ref('fct_orders') }}
    group by customer_id
)

select
    c.customer_id,
    c.state,
    c.signup_date,
    c.acquisition_channel,
    o.first_order_date,
    o.last_order_date,
    coalesce(o.orders, 0) as orders,
    coalesce(o.lifetime_net_brl, 0)::decimal(14, 2) as lifetime_net_brl
from customers c
left join orders o using (customer_id)
