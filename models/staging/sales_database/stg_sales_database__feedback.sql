select
    concat(feedback_id, '_', order_id) as feedback_id,
    order_id,
    safe_cast(feedback_score as int64) as feedback_score,
    datetime(safe.parse_timestamp('%Y-%m-%d %H:%M:%S', feedback_form_sent_date), "Europe/Paris") as feedback_form_sent_at,
    datetime(safe.parse_timestamp('%Y-%m-%d %H:%M:%S', feedback_answer_date), "Europe/Paris") as feedback_answered_at
from {{ source('sales_database', 'feedback') }}
