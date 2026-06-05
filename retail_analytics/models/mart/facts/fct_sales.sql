/* 1 row = 1 order item
best for 
product analytics
category sales
margin analysis
brand reporting
*/ 
with sales as (

    select *
    from {{ ref('int_order_item_enriched') }}

),

reconciliation as (

    select *
    from {{ ref('int_order_financial_reconciliation') }}

)

select

    ------------------------------------------------
    -- business grain
    ------------------------------------------------

    s.order_item_id,

    s.order_id,

    s.product_id,

    s.customer_id,

    ------------------------------------------------
    -- dates
    ------------------------------------------------

    cast(
        s.order_date as date
    ) as order_date,

    ------------------------------------------------
    -- dimensions
    ------------------------------------------------

    s.order_status,

    s.sales_channel,

    s.category,

    s.subcategory,

    s.brand,

    ------------------------------------------------
    -- measures
    ------------------------------------------------

    s.quantity,

    s.unit_price,

    s.discount_amount,

    s.line_total,

    s.estimated_cost,

    s.gross_margin,

    s.gross_margin_pct,

    ------------------------------------------------
    -- reconciliation measures
    ------------------------------------------------

    r.net_order_revenue,

    r.payment_coverage_ratio,

    r.reconciliation_status,

    ------------------------------------------------
    -- analytical flags
    ------------------------------------------------

    s.is_discontinued_product_sale,

    s.has_negative_quantity,

    s.has_extreme_price,

    s.has_missing_product_reference,

    s.has_missing_order_reference,

    r.is_missing_payment,

    r.has_payment_mismatch,

    r.has_order_total_mismatch,

    ------------------------------------------------
    -- quality scoring
    ------------------------------------------------

    s.anomaly_score
    +
    r.anomaly_score

    as total_anomaly_score

from sales s

left join reconciliation r
    on s.order_id=r.order_id