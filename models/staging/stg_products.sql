select
    product_id,
    lower(category) as category,
    cast(list_price_brl as decimal(12, 2)) as list_price_brl
from {{ source('raw', 'raw_products') }}
