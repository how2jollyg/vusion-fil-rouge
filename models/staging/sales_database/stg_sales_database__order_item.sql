with casted as (

    select
        order_id,
        product_id,
        seller_id,
        pickup_limit_date,
        safe_cast(price as numeric) as unit_price,
        safe_cast(shipping_cost as numeric) as shipping_cost,
        safe_cast(quantity as int64) as item_quantity
    from {{ source('sales_database', 'order_item') }}

)

select
    concat(order_id, '_', product_id) as order_item_id,
    order_id,
    product_id,
    seller_id,
    -- format brut : '2018-01-31 17:16:00.000000 UTC'
    datetime(
        safe.parse_timestamp('%Y-%m-%d %H:%M:%E*S', replace(pickup_limit_date, ' UTC', '')),
        "Europe/Paris"
    ) as picked_up_limited_at,
    unit_price,
    shipping_cost,
    item_quantity,
    (unit_price * item_quantity) + shipping_cost as total_order_item_amount
from casted
