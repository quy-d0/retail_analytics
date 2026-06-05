/* 
To create one current customer version.
Handle SCD-like customer records: same customer_id, different updated_at, different loyalty status
*/
with customers as (

    select *
    from {{ ref('stg_customers') }}

),

ranked as (

    select

        *,

        row_number() over (

            partition by customer_id
            order by
                updated_at desc,
                signup_date desc

        ) as latest_record_rank

    from customers

)

select

    customer_id,

    first_name,
    last_name,

    email,
    phone,

    gender,

    date_of_birth,

    case

        when date_of_birth is null
            then null

        when signup_date is null
            then null

        when date_of_birth > signup_date
            then null

        else

            date_diff(
                'year',
                date_of_birth,
                cast(signup_date as date)
            )

    end as customer_age,

    city,
    state,
    country,

    loyalty_status,

    is_active,

    signup_date,
    updated_at

from ranked

where latest_record_rank = 1