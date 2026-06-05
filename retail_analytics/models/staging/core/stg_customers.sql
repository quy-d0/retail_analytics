
/*=============== issues:

duplicates
SCD-like updates
invalid emails
future DOBs
whitespace
unicode corruption
country standardisation
casing issues
===============*/

with source as (

    select *
    from {{ source('raw','customers') }}

),

cleaned as (

    select

        -----------------------------------------
        -- keys
        -----------------------------------------

        trim(customer_id) as customer_id,

        -----------------------------------------
        -- name cleanup
        -----------------------------------------

        trim(
            replace(first_name,'​','')
        ) as first_name,

        trim(
            replace(last_name,'​','')
        ) as last_name,

        -----------------------------------------
        -- email normalization
        -----------------------------------------

        lower(
            trim(email)
        ) as email,

        -----------------------------------------
        -- phone normalization
        -----------------------------------------

        regexp_replace(
            phone,
            '[^0-9+]', '', 'g'
        ) as phone,

        -----------------------------------------
        -- gender standardization
        -----------------------------------------

        case

            when lower(trim(gender))
                in ('m','male')
            then 'Male'

            when lower(trim(gender))
                in ('f','female')
            then 'Female'

            else 'Unknown'

        end as gender,

        -----------------------------------------
        -- date cleanup
        -----------------------------------------

        case

            when date_of_birth > current_date
            then null

            else date_of_birth

        end as date_of_birth,

        signup_date,
        updated_at,

        -----------------------------------------
        -- geography cleanup
        -----------------------------------------

        trim(city) as city,

        upper(
            trim(state)
        ) as state,

        case

            when lower(trim(country))
                in ('aus','australia','au')
            then 'Australia'

            when lower(trim(country))
                in ('new zealand','nz')

            then 'New Zealand'

            when lower(trim(country))
                in ('n/a','null')

            then null

            else trim(country)

        end as country,

        -----------------------------------------
        -- loyalty cleanup
        -----------------------------------------

        case

            when lower(trim(loyalty_status))='bronze'
            then 'Bronze'

            when lower(trim(loyalty_status))='silver'
            then 'Silver'

            when lower(trim(loyalty_status))='gold'
            then 'Gold'

            else null

        end as loyalty_status,

        is_active

    from source

),

dq_flags as (

    select

        *,

        -----------------------------------------
        -- email validation
        -----------------------------------------

        case

            when regexp_matches(
                email,
                '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$'
            )

            then true

            else false

        end as is_valid_email,

        -----------------------------------------
        -- duplicate email detection
        -----------------------------------------

        count(*) over (

            partition by email

        ) as email_record_count,

        -----------------------------------------
        -- customer version count
        -----------------------------------------

        count(*) over (

            partition by customer_id

        ) as customer_version_count,

        -----------------------------------------
        -- potential SCD indicator
        -----------------------------------------

        row_number() over (

            partition by customer_id
            order by updated_at desc

        ) as customer_recency_rank

    from cleaned

)

select *
from dq_flags