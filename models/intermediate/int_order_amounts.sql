select
    order_id,
    count(*) as item_lines,
    sum(quantity) as units,
    sum(line_total_brl) as gross_brl
from {{ ref('stg_order_items') }}
group by order_id
