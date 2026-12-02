select
    order_id,
    cast(line_number as integer) as line_number,
    product_id,
    cast(quantity as integer) as quantity,
    cast(unit_price_brl as decimal(12, 2)) as unit_price_brl,
    cast(quantity as integer) * cast(unit_price_brl as decimal(12, 2)) as line_total_brl
from {{ source('raw', 'raw_order_items') }}
