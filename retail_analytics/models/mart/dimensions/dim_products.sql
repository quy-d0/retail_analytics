select

    ------------------------------------------------
    -- business key
    ------------------------------------------------

    product_id,

    sku,

    ------------------------------------------------
    -- descriptive attributes
    ------------------------------------------------

    product_name,

    category,

    subcategory,

    brand,

    ------------------------------------------------
    -- commercial attributes
    ------------------------------------------------

    cost_price,

    retail_price,

    launch_date,

    discontinued_flag,

    ------------------------------------------------
    -- derived business metrics
    ------------------------------------------------

    case

        when cost_price is null
            or retail_price is null

        then null

        else

            retail_price
            -
            cost_price

    end as standard_margin,

    case

        when retail_price is null
            or retail_price = 0

        then null

        else

            (
                retail_price
                -
                cost_price
            )

            / retail_price

    end as standard_margin_pct,

    ------------------------------------------------
    -- business classifications
    ------------------------------------------------

    case

        when retail_price >= 500
        then 'Premium'

        when retail_price >= 100
        then 'Mid Market'

        else 'Budget'

    end as pricing_tier,

    case

        when discontinued_flag=true
        then 'Discontinued'

        else 'Active'

    end as product_status

from {{ ref('stg_products') }}