with source as (

    select *
    from {{ source('raw','orders') }}

),

cleaned as (

    select

        ---------------------------------------
        -- identifiers
        ---------------------------------------

        trim(order_id) as order_id,

        trim(customer_id) as customer_id,

        ---------------------------------------
        -- dates
        ---------------------------------------

        cast(order_date as DATETIME)
            as order_date,

        ---------------------------------------
        -- status normalization
        ---------------------------------------

        case

            when lower(trim(order_status))
                in ('completed','complete')
            then 'Completed'

            when lower(trim(order_status))
                in ('pending')
            then 'Pending'

            when lower(trim(order_status))
                in ('refund','refunded')
            then 'Refunded'

            when lower(trim(order_status))
                in ('cancelled','canceled')
            then 'Cancelled'

            else 'Unknown'

        end as order_status,

        ---------------------------------------
        -- sales channel
        ---------------------------------------

        trim(sales_channel)
            as sales_channel,

        ---------------------------------------
        -- shipping geography
        ---------------------------------------

        trim(shipping_city)
            as shipping_city,

        upper(
            trim(shipping_state)
        ) as shipping_state,

        case

            when lower(trim(shipping_country))
                in ('aus','australia','au')

            then 'Australia'

            when lower(trim(shipping_country))
                in ('nz','new zealand')

            then 'New Zealand'

            else trim(shipping_country)

        end as shipping_country,

        ---------------------------------------
        -- financials
        ---------------------------------------

        cast(shipping_cost as DECIMAL(18,2))
            as shipping_cost,

        cast(order_total as DECIMAL(18,2))
            as order_total

    from source

),

dq_flags as (

    select

        *,

        ---------------------------------------
        -- duplicate order detection
        ---------------------------------------

        count(*) over (

            partition by order_id

        ) as order_record_count,

        ---------------------------------------
        -- missing customer id
        ---------------------------------------

        case

            when customer_id is null
            then true

            else false

        end as is_missing_customer_id,

        ---------------------------------------
        -- future order detection
        ---------------------------------------

        case

            when order_date > current_timestamp
            then true

            else false

        end as is_future_order,

        ---------------------------------------
        -- missing shipping state
        ---------------------------------------

        case

            when shipping_state is null
            then true

            else false

        end as is_missing_shipping_state,

        ---------------------------------------
        -- invalid totals
        ---------------------------------------

        case

            when order_total < 0
            then true

            else false

        end as is_negative_order_total

    from cleaned

)

select *
from dq_flags