with seller_orders as (

    select
        seller_id,
        order_id,
        total_order_item_amount,
        item_quantity
    from {{ ref('stg_sales_database__order_item') }}

),

orders_summary as (

    select
        seller_id,
        count(distinct order_id) as total_orders,
        sum(item_quantity) as total_items_sold,
        sum(total_order_item_amount) as total_revenue
    from seller_orders
    group by seller_id

),

feedback_by_order as (

    select
        oi.seller_id,
        f.feedback_score
    from {{ ref('stg_sales_database__order_item') }} as oi
    inner join {{ ref('stg_sales_database__feedback') }} as f
        on oi.order_id = f.order_id

),

feedback_summary as (

    select
        seller_id,
        avg(feedback_score) as average_feedback_score,
        count(*) as total_feedbacks
    from feedback_by_order
    group by seller_id

),

delivery_summary as (

    select
        oi.seller_id,
        avg(date_diff(date(o.delivered_at), date(o.order_created_at), day)) as average_delivery_days
    from {{ ref('stg_sales_database__order_item') }} as oi
    inner join {{ ref('stg_sales_database__order') }} as o
        on oi.order_id = o.order_id
    where o.delivered_at is not null
    group by oi.seller_id

)

select
    s.seller_id,
    s.seller_city,
    s.seller_state,
    coalesce(os.total_orders, 0) as total_orders,
    coalesce(os.total_items_sold, 0) as total_items_sold,
    coalesce(os.total_revenue, 0) as total_revenue,
    fs.average_feedback_score,
    coalesce(fs.total_feedbacks, 0) as total_feedbacks,
    ds.average_delivery_days
from {{ ref('stg_sales_database__seller') }} as s
left join orders_summary as os on s.seller_id = os.seller_id
left join feedback_summary as fs on s.seller_id = fs.seller_id
left join delivery_summary as ds on s.seller_id = ds.seller_id