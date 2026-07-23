{% snapshot seller_snapshot %}

{{
    config(
        target_schema='snapshots',
        unique_key='seller_id',
        strategy='check',
        check_cols=['seller_zip_code', 'seller_city', 'seller_state'],
    )
}}

select
    seller_id,
    seller_zip_code,
    seller_city,
    seller_state
from {{ source('sales_database', 'seller') }}

{% endsnapshot %}
