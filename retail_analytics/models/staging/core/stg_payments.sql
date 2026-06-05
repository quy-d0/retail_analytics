/* 
payment amount mismatches 
missing payments
duplicate payment IDs
invalid gateway statuse
==> require financial reconciliation modeling
*/

with source as (

    select *
    from {{ source('raw','payments') }}

),

cleaned as (

    select

        --------------------------------------
        -- identifiers
        --------------------------------------

        trim(payment_id) as payment_id,

        trim(order_id) as order_id,

        --------------------------------------
        -- timestamps
        --------------------------------------

        cast(payment_date as DATETIME)
            as payment_date,

        --------------------------------------
        -- payment method normalization
        --------------------------------------

        case

            when lower(trim(payment_method))
                = 'credit card'

            then 'Credit Card'

            when lower(trim(payment_method))
                = 'paypal'

            then 'PayPal'

            when lower(trim(payment_method))
                = 'bank transfer'

            then 'Bank Transfer'

            when lower(trim(payment_method))
                = 'gift card'

            then 'Gift Card'

            else 'Unknown'

        end as payment_method,

        --------------------------------------
        -- status normalization
        --------------------------------------

        case

            when lower(trim(payment_status))
                = 'paid'

            then 'Paid'

            when lower(trim(payment_status))
                = 'failed'

            then 'Failed'

            when lower(trim(payment_status))
                = 'pending'

            then 'Pending'

            else 'Unknown'

        end as payment_status,

        --------------------------------------
        -- financial values
        --------------------------------------

        cast(amount_paid as DECIMAL(18,2))
            as amount_paid

    from source

),

dq_flags as (

    select

        *,

        --------------------------------------
        -- duplicate payment id detection
        --------------------------------------

        count(*) over (

            partition by payment_id

        ) as payment_id_record_count,

        --------------------------------------
        -- unsupported gateway response
        --------------------------------------

        case

            when payment_status='Unknown'
            then true
            else false

        end as has_invalid_payment_status,

        --------------------------------------
        -- suspicious payment amount
        --------------------------------------

        case

            when amount_paid < 0
            then true

            else false

        end as has_negative_payment,

        --------------------------------------
        -- duplicate business payment check
        --------------------------------------

        count(*) over (

            partition by
                order_id,
                amount_paid,
                payment_date

        ) as potential_duplicate_payment_count

    from cleaned

)

select *
from dq_flags