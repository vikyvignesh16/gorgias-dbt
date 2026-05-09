{{ config(materialized='table') }}

SELECT
    COALESCE(helpdesk, 'Unknown')                   AS helpdesk,
    COUNT(DISTINCT domain)                          AS domain_count,
    COUNTIF(status = 'page exists')                 AS domains_with_reviews,
    ROUND(AVG(avg_rating), 2)                       AS avg_rating,
    ROUND(AVG(pct_positive), 1)                     AS avg_pct_positive,
    ROUND(AVG(pct_neutral), 1)                      AS avg_pct_neutral,
    ROUND(AVG(pct_negative), 1)                     AS avg_pct_negative,
    ROUND(AVG(pct_customer_service), 1)             AS avg_pct_customer_service

FROM {{ ref('int_trustpilot__domain_metrics') }}

GROUP BY 1
ORDER BY domain_count DESC
