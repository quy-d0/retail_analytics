/* 
return without refund
refund integrity checks
return status normalization
return quality flags

Impact net revenue, refund reporting, customer satisfaction metrics and product quality analytics
*/
with source as (

    select *
    from {{ source('raw','returns') }}

),

cleaned as (

    select

        --------------------------------------
        -- identifiers
        --------------------------------------

        trim(return_id) as return_id,

        trim(order_id) as order_id,

        trim(product_id) as product_id,

        --------------------------------------
        -- timestamps
        --------------------------------------

        cast(return_date as timestamp)
            as return_date,

        --------------------------------------
        -- reason normalization
        --------------------------------------

        trim(return_reason)
            as return_reason,

        --------------------------------------
        -- status normalization
        --------------------------------------

        case

            when lower(trim(return_status))
                = 'refunded'

            then 'Refunded'

            when lower(trim(return_status))
                = 'pending'

            then 'Pending'

            when lower(trim(return_status))
                = 'rejected'

            then 'Rejected'

            else 'Unknown'

        end as return_status,

        --------------------------------------
        -- financial values
        --------------------------------------

        cast(refund_amount as DECIMAL(18,2))
            as refund_amount

    from source

),

dq_flags as (

    select

        *,

        --------------------------------------
        -- missing refund
        --------------------------------------

        case

            when refund_amount = 0
            then true

            else false

        end as is_zero_refund,

        --------------------------------------
        -- invalid negative refund
        --------------------------------------

        case

            when refund_amount < 0
            then true

            else false

        end as has_negative_refund,

        --------------------------------------
        -- status / refund consistency
        --------------------------------------

        case

            when
                return_status='Refunded'
                and refund_amount=0

            then true

            else false

        end as has_refund_reconciliation_issue,

        --------------------------------------
        -- duplicate return detection
        --------------------------------------

        count(*) over (

            partition by return_id

        ) as return_record_count

    from cleaned

)

select *
from dq_flags