/* 
Purpose:

sales detail analytics
margin analysis
product analytics
category reporting

*/ 
with order_items as (

    select *
    from {{ ref('stg_order_items') }}

),

orders as (

    select *
    from {{ ref('stg_orders') }}

),

products as (

    select *
    from {{ ref('stg_products') }}

)

select

    ------------------------------------------------
    -- order item grain
    ------------------------------------------------

    oi.order_item_id,

    oi.order_id,

    oi.product_id,

    ------------------------------------------------
    -- order enrichment
    ------------------------------------------------

    o.customer_id,

    o.order_date,

    o.order_status,

    o.sales_channel,

    ------------------------------------------------
    -- product enrichment
    ------------------------------------------------

    p.product_name,

    p.category,

    p.subcategory,

    p.brand,

    p.discontinued_flag,

    ------------------------------------------------
    -- sales measures
    ------------------------------------------------

    oi.quantity,

    oi.unit_price,

    oi.discount_amount,

    oi.line_total,

    ------------------------------------------------
    -- financial enrichment
    ------------------------------------------------

    p.cost_price,

    (

        oi.quantity
        *
        p.cost_price

    ) as estimated_cost,

    (

        oi.line_total
        -
        (
            oi.quantity
            *
            p.cost_price
        )

    ) as gross_margin,

    case

        when oi.line_total=0
        then null

        else

            (

                oi.line_total
                -
                (
                    oi.quantity
                    *
                    p.cost_price
                )

            )

            / oi.line_total

    end as gross_margin_pct,

    ------------------------------------------------
    -- integrity flags
    ------------------------------------------------

    case

        when p.product_id is null
        then true

        else false

    end as has_missing_product_reference,

    case

        when p.discontinued_flag=true
        then true

        else false

    end as is_discontinued_product_sale,

    case

        when oi.quantity < 0
        then true

        else false

    end as has_negative_quantity,

    case

        when oi.unit_price >= 999999
        then true

        else false

    end as has_extreme_price,

    case

        when o.order_id is null
        then true

        else false

    end as has_missing_order_reference,

    ------------------------------------------------
    -- quality scoring
    ------------------------------------------------

    (

        cast(

            case
                when p.product_id is null
                then 1
                else 0
            end

            as integer

        )

        +

        cast(

            case
                when oi.quantity < 0
                then 1
                else 0
            end

            as integer

        )

        +

        cast(

            case
                when oi.unit_price >= 999999
                then 1
                else 0
            end

            as integer

        )

        +

        cast(

            case
                when o.order_id is null
                then 1
                else 0
            end

            as integer

        )

    ) as anomaly_score

from order_items oi

left join orders o
    on oi.order_id=o.order_id

left join products p
    on oi.product_id=p.product_id