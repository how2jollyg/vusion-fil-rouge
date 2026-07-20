with orders_summary as (

    select
        o.user_id,
        sum((oi.unit_price * item_quantity) + oi.shipping_cost) as total_amount_spent,
        sum(oi.item_quantity) as total_items,
        count(distinct product_id) as total_distinct_items,
        count(distinct o.order_id) as total_orders
    from {{ ref('stg_sales_database__order_item') }} as oi
    inner join {{ ref('stg_sales_database__order') }} as o
        on oi.order_id = o.order_id
    group by o.user_id

),

product_summary as (

    select
        o.user_id,
        oi.product_id,
        row_number() over (
            partition by o.user_id
            order by sum(item_quantity) desc
        ) as rn
    from {{ ref('stg_sales_database__order_item') }} as oi
    inner join {{ ref('stg_sales_database__order') }} o
        on oi.order_id = o.order_id
    group by o.user_id, oi.product_id

)

select
    o.user_id,
    u.user_city,
    u.user_state,
    o.total_amount_spent,
    o.total_items,
    o.total_distinct_items,
    o.total_orders,
    p.product_id as favorite_product_id
from {{ ref('stg_sales_database__user') }} as u
inner join orders_summary o on u.user_id = o.user_id
left join product_summary p
    on o.user_id = p.user_id
    and p.rn = 1
