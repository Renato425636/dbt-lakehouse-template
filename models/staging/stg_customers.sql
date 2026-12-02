select
    customer_id,
    upper(state) as state,
    cast(signup_date as date) as signup_date,
    lower(acquisition_channel) as acquisition_channel
from {{ source('raw', 'raw_customers') }}
