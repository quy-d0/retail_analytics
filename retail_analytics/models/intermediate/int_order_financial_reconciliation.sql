/* Purpose: Finance controls, payment reconciliation and order-level anomalies
The join of
stg_orders
stg_order_items
stg_payments
stg_returns

and address anomalies:
- missing payments
- orphan detection via joins
- order total reconciliation
- payment mismatches
- return impact

AND 

#1 Join-based orphan detection
#2 Product integrity validation
#3 Net revenue
#4 Payment coverage ratio
#5 Reconciliation classification
#6 Anomaly score

*/ with orders as (

    select *
    from {{ ref('stg_orders') }}

),

order_items as (

    select *
    from {{ ref('stg_order_items') }}

),

payments as (

    select *
    from {{ ref('stg_payments') }}

),

returns as (

    select *
    from {{ ref('stg_returns') }}

),

products as (

    select *
    from {{ ref('stg_products') }}

),

-------------------------------------------------
-- EXISTING
-- aggregate line items
-------------------------------------------------

order_item_summary as (

    select

        order_id,

        count(*) as item_count,

        sum(line_total)
            as calculated_order_total

    from order_items

    group by 1

),

-------------------------------------------------
-- NEW ADDITION #1
-- TRUE JOIN-BASED ORPHAN DETECTION
-------------------------------------------------

invalid_order_refs as (

    select

        oi.order_id,

        count(*) as orphan_item_count

    from order_items oi

    left join orders o
        on oi.order_id=o.order_id

    where o.order_id is null

    group by 1

),

-------------------------------------------------
-- NEW ADDITION #2
-- PRODUCT REFERENTIAL INTEGRITY
-------------------------------------------------

invalid_product_refs as (

    select

        oi.order_id,

        count(*) as invalid_product_count

    from order_items oi

    left join products p
        on oi.product_id=p.product_id

    where p.product_id is null

    group by 1

),

-------------------------------------------------
-- EXISTING
-- aggregate payments
-------------------------------------------------

payment_summary as (

    select

        order_id,

        count(*) as payment_count,

        sum(amount_paid)
            as total_paid

    from payments

    group by 1

),

-------------------------------------------------
-- EXISTING
-- aggregate returns
-------------------------------------------------

return_summary as (

    select

        order_id,

        count(*) as return_count,

        sum(refund_amount)
            as total_refunded

    from returns

    group by 1

)

select

    --------------------------------------------
    -- order base
    --------------------------------------------

    o.order_id,

    o.customer_id,

    o.order_date,

    o.order_status,

    o.order_total,

    o.shipping_cost,

    --------------------------------------------
    -- order item reconciliation
    --------------------------------------------

    i.item_count,

    i.calculated_order_total,

    --------------------------------------------
    -- NEW ADDITION #1 output
    --------------------------------------------

    coalesce(
        io.orphan_item_count,
        0
    ) as orphan_item_count,

    --------------------------------------------
    -- NEW ADDITION #2 output
    --------------------------------------------

    coalesce(
        ip.invalid_product_count,
        0
    ) as invalid_product_count,

    --------------------------------------------
    -- payment reconciliation
    --------------------------------------------

    p.payment_count,

    p.total_paid,

    --------------------------------------------
    -- return reconciliation
    --------------------------------------------

    r.return_count,

    r.total_refunded,

    --------------------------------------------
    -- EXISTING
    -- missing payment detection
    --------------------------------------------

    case

        when p.order_id is null
        then true

        else false

    end as is_missing_payment,

    --------------------------------------------
    -- EXISTING
    -- order total mismatch
    --------------------------------------------

    case

        when abs(

            coalesce(
                i.calculated_order_total,
                0
            )

            + coalesce(
                o.shipping_cost,
                0
            )

            - o.order_total

        ) > 0.01

        then true

        else false

    end as has_order_total_mismatch,

    --------------------------------------------
    -- EXISTING
    -- payment mismatch
    --------------------------------------------

    case

        when abs(

            coalesce(
                p.total_paid,
                0
            )

            - o.order_total

        ) > 0.01

        then true

        else false

    end as has_payment_mismatch,

    --------------------------------------------
    -- NEW ADDITION #1 output
    --------------------------------------------

    case

        when coalesce(
            io.orphan_item_count,
            0
        ) > 0

        then true

        else false

    end as has_orphan_activity,

    --------------------------------------------
    -- NEW ADDITION #2 output
    --------------------------------------------

    case

        when coalesce(
            ip.invalid_product_count,
            0
        ) > 0

        then true

        else false

    end as has_invalid_product_activity,

    --------------------------------------------
    -- NEW ADDITION #3
    -- REVENUE METRICS
    --------------------------------------------

    coalesce(
        i.calculated_order_total,
        0
    ) as gross_order_revenue,

    coalesce(
        i.calculated_order_total,
        0
    )
    -
    coalesce(
        r.total_refunded,
        0
    ) as net_order_revenue,

    --------------------------------------------
    -- NEW ADDITION #4
    -- PAYMENT COVERAGE
    --------------------------------------------

    case

        when o.order_total=0
        then null

        else

            coalesce(
                p.total_paid,
                0
            )

            / o.order_total

    end as payment_coverage_ratio,

    --------------------------------------------
    -- NEW ADDITION #5
    -- RECONCILIATION CLASSIFICATION
    --------------------------------------------

    case

        when p.order_id is null
        then 'Missing Payment'

        when abs(

            coalesce(
                p.total_paid,
                0
            )

            - o.order_total

        ) > 0.01

        then 'Payment Mismatch'

        when abs(

            coalesce(
                i.calculated_order_total,
                0
            )

            + coalesce(
                o.shipping_cost,
                0
            )

            - o.order_total

        ) > 0.01

        then 'Order Reconciliation Failure'

        when coalesce(
            io.orphan_item_count,
            0
        ) > 0

        then 'Orphan Activity'

        when coalesce(
            ip.invalid_product_count,
            0
        ) > 0

        then 'Invalid Product Reference'

        else 'Healthy'

    end as reconciliation_status,

    --------------------------------------------
    -- NEW ADDITION #6
    -- ANOMALY SCORE
    --------------------------------------------

    (

        cast(

            case
                when p.order_id is null
                then 1
                else 0
            end

            as integer

        )

        +

        cast(

            case
                when abs(

                    coalesce(
                        p.total_paid,
                        0
                    )

                    - o.order_total

                ) > 0.01

                then 1
                else 0
            end

            as integer

        )

        +

        cast(

            case
                when abs(

                    coalesce(
                        i.calculated_order_total,
                        0
                    )

                    + coalesce(
                        o.shipping_cost,
                        0
                    )

                    - o.order_total

                ) > 0.01

                then 1
                else 0
            end

            as integer

        )

        +

        cast(

            case
                when coalesce(
                    io.orphan_item_count,
                    0
                ) > 0

                then 1
                else 0
            end

            as integer

        )

        +

        cast(

            case
                when coalesce(
                    ip.invalid_product_count,
                    0
                ) > 0

                then 1
                else 0
            end

            as integer

        )

    ) as anomaly_score

from orders o

left join order_item_summary i
    on o.order_id=i.order_id

left join invalid_order_refs io
    on o.order_id=io.order_id

left join invalid_product_refs ip
    on o.order_id=ip.order_id

left join payment_summary p
    on o.order_id=p.order_id

left join return_summary r
    on o.order_id=r.order_id