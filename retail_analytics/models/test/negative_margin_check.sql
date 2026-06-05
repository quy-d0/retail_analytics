
select *

from {{ ref('fct_sales') }}

where gross_margin < -1000