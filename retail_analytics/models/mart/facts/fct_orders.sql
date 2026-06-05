/* 1 row = 1 order

best for 

AOV (average order value)
payment reconciliation
order conversion
returns analysis
channel reporting
customer order behaviour

*/ 

with reconciliation as (

    select *
    from {{ ref('int_order_financial_reconciliation') }}

),

orders as (

    select *
    from {{ ref('stg_orders') }}

)

select

    ------------------------------------------------
    -- grain
    ------------------------------------------------

    r.order_id,

    r.customer_id,

    ------------------------------------------------
    -- dates
    ------------------------------------------------

    cast(
        r.order_date as date
    ) as order_date,

    ------------------------------------------------
    -- order dimensions
    ------------------------------------------------

    r.order_status,

    o.sales_channel,

    o.shipping_city,

    o.shipping_state,

    o.shipping_country,

    ------------------------------------------------
    -- financial measures
    ------------------------------------------------

    r.order_total,

    r.shipping_cost,

    r.gross_order_revenue,

    r.net_order_revenue,

    r.total_paid,

    r.total_refunded,

    ------------------------------------------------
    -- operational measures
    ------------------------------------------------

    r.item_count,

    r.payment_count,

    r.return_count,

    ------------------------------------------------
    -- derived KPI measures
    ------------------------------------------------

    case

        when r.item_count=0
        then null

        else

            r.order_total
            / r.item_count

    end as avg_item_value,

    case

        when r.order_total=0
        then null

        else

            r.total_refunded
            / r.order_total

    end as refund_ratio,

    ------------------------------------------------
    -- reconciliation metadata
    ------------------------------------------------

    r.payment_coverage_ratio,

    r.reconciliation_status,

    ------------------------------------------------
    -- anomaly flags
    ------------------------------------------------

    r.is_missing_payment,

    r.has_payment_mismatch,

    r.has_order_total_mismatch,

    r.has_orphan_activity,

    r.has_invalid_product_activity,

    ------------------------------------------------
    -- scoring
    ------------------------------------------------

    r.anomaly_score

from reconciliation r

left join orders o
    on r.order_id=o.order_id