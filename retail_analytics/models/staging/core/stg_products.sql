with source as (

    select *
    from {{ source('raw','products') }}

),

cleaned as (

    select

        -----------------------------------
        -- identifiers
        -----------------------------------

        trim(product_id) as product_id,

        upper(
            trim(sku)
        ) as sku,

        -----------------------------------
        -- text normalization
        -----------------------------------

        trim(product_name) as product_name,

        case

            when lower(trim(category))
                = 'electronics'

            then 'Electronics'

            when lower(trim(category))
                = 'home'

            then 'Home'

            when lower(trim(category))
                = 'office supplies'

            then 'Office Supplies'

            else trim(category)

        end as category,

        trim(subcategory) as subcategory,

        coalesce(

            trim(brand),

            'Unknown'

        ) as brand,

        -----------------------------------
        -- numeric cleanup
        -----------------------------------

        cast(cost_price as decimal(18,2))
            as cost_price,

        cast(retail_price as decimal(18,2))
            as retail_price,

        launch_date,

        discontinued_flag

    from source

),

dq_flags as (

    select

        *,

        -----------------------------------
        -- duplicate SKU detection
        -----------------------------------

        count(*) over (

            partition by sku

        ) as sku_record_count,

        -----------------------------------
        -- missing retail price
        -----------------------------------

        case

            when retail_price is null
            then true

            else false

        end as is_missing_retail_price,

        -----------------------------------
        -- price integrity
        -----------------------------------

        case

            when cost_price > retail_price
            then true

            else false

        end as has_negative_margin,

        -----------------------------------
        -- suspicious price outlier
        -----------------------------------

        case

            when retail_price > 10000
            then true

            else false

        end as is_price_outlier,

        -----------------------------------
        -- catalog health
        -----------------------------------

        case

            when discontinued_flag = true
            then true

            else false

        end as is_discontinued

    from cleaned

)

select *
from dq_flags