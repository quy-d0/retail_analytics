select

    customer_id,

    first_name,

    last_name,

    email,

    phone,

    gender,

    date_of_birth,

    customer_age,

    signup_date,

    city,

    state,

    country,

    loyalty_status,

    is_active,

    updated_at,

    case

        when customer_age < 25
        then '18-24'

        when customer_age < 35
        then '25-34'

        when customer_age < 45
        then '35-44'

        when customer_age < 55
        then '45-54'

        else '55+'

    end as age_band

from {{ ref('int_customer_latest') }}