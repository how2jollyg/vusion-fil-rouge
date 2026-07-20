select
    order_id,
    user_name as user_id,
    order_status,
    datetime(safe.parse_timestamp('%m/%d/%Y %H:%M', order_date), "Europe/Paris") as order_created_at,
    datetime(safe.parse_timestamp('%m/%d/%Y %H:%M', order_approved_date), "Europe/Paris") as order_approved_at,
    datetime(safe.parse_timestamp('%m/%d/%Y %H:%M', pickup_date), "Europe/Paris") as picked_up_at,
    datetime(safe.parse_timestamp('%m/%d/%Y %H:%M', delivered_date), "Europe/Paris") as delivered_at,
    datetime(safe.parse_timestamp('%m/%d/%Y %H:%M', estimated_time_delivery), "Europe/Paris") as estimated_time_delivery
from {{ source('sales_database', 'order') }}
