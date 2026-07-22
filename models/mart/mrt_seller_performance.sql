select
    seller_id,
    seller_city,
    seller_state,
    total_orders,
    total_items_sold,
    total_revenue,
    average_feedback_score,
    total_feedbacks,
    average_delivery_days,
    rank() over (order by total_revenue desc) as revenue_rank
from {{ ref('int_sales_database__seller') }}
where total_orders > 0