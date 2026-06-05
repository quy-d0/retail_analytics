select *

from {{ ref('fct_sales') }}

where total_anomaly_score >= 5