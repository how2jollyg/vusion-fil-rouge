select
    date_trunc(order_created_at, day) as report_date,
    user_state,
    count(distinct order_id) as total_orders,
    avg(total_distinct_items) as average_total_distinct_items,
    safe_divide(sum(sum_feedback_score), sum(total_feedbacks)) as average_feedback_score,
    avg(total_order_amount) as average_total_order_amount
from {{ ref('int_sales_database__order') }}
group by report_date, user_state
