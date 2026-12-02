-- Gross value in fct_orders must equal the sum of its order lines.
-- Catches fan-out joins and dropped lines.
select f.order_id, f.gross_brl, sum(i.line_total_brl) as lines_total
from {{ ref('fct_orders') }} f
join {{ ref('stg_order_items') }} i using (order_id)
group by f.order_id, f.gross_brl
having abs(f.gross_brl - sum(i.line_total_brl)) > 0.01
