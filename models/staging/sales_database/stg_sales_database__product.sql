select
    product_id,
    coalesce(product_category, 'other') as product_category,
    cast(safe_cast(product_name_lenght as float64) as int64) as product_name_lenght,
    cast(safe_cast(product_description_lenght as float64) as int64) as product_description_lenght,
    cast(safe_cast(product_photos_qty as float64) as int64) as product_photos_qty,
    cast(safe_cast(product_weight_g as float64) as int64) as product_weight_g,
    cast(safe_cast(product_length_cm as float64) as int64) as product_length_cm,
    cast(safe_cast(product_height_cm as float64) as int64) as product_height_cm,
    cast(safe_cast(product_width_cm as float64) as int64) as product_width_cm
from {{ source('sales_database', 'product') }}
