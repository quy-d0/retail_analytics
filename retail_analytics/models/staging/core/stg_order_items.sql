
/* indicate Revenue truth usually lives at line-item grain
==> analytics mart (fct_sales) will largely be built from this table.

Issues: 
orphaned order references
invalid product IDs
negative quantities
extreme unit prices
transactional integrity flags
*/

with source as (

    select *
    from {{ source('raw','order_items') }}

),

cleaned as (

    select

        ---------------------------------------
        -- identifiers
        ---------------------------------------

        trim(order_item_id) as order_item_id,

        trim(order_id) as order_id,

        trim(product_id) as product_id,

        ---------------------------------------
        -- numeric normalization
        ---------------------------------------

        cast(quantity as integer)
            as quantity,

        cast(unit_price as DECIMAL(18,2))
            as unit_price,

        cast(discount_amount as DECIMAL(18,2))
            as discount_amount,

        cast(line_total as DECIMAL(18,2))
            as line_total

    from source

),

dq_flags as (

    select

        *,

        ---------------------------------------
        -- orphaned order reference
        ---------------------------------------

        case

            when order_id='ORD999999'
            then true

            else false

        end as is_orphaned_order,

        ---------------------------------------
        -- invalid product reference
        ---------------------------------------

        case

            when product_id='PROD99999'
            then true

            else false

        end as is_invalid_product,

        ---------------------------------------
        -- quantity anomaly
        ---------------------------------------

        case

            when quantity <= 0
            then true

            else false

        end as has_nonpositive_quantity,

        ---------------------------------------
        -- price outlier
        ---------------------------------------

        case

            when unit_price >= 999999
            then true

            else false

        end as is_price_outlier,

        ---------------------------------------
        -- negative line total
        ---------------------------------------

        case

            when line_total < 0
            then true

            else false

        end as is_negative_line_total,

        ---------------------------------------
        -- line math validation
        ---------------------------------------

        round(
            (
                quantity * unit_price
            )
            -
            discount_amount,
            2
        ) as expected_line_total,

        case

            when abs(

                round(
                    (
                        quantity * unit_price
                    )
                    -
                    discount_amount,
                    2
                )

                - line_total

            ) > 0.01

            then true

            else false

        end as has_line_total_mismatch

    from cleaned

)

select *
from dq_flags