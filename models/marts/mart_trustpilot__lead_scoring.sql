{{ config(materialized='table') }}

WITH scored AS (
    SELECT
        domain,
        ecommerce_platform,
        helpdesk,
        estimated_gmv_band,
        total_review_count,
        analysed_review_count,
        avg_rating,
        pct_positive,
        pct_neutral,
        pct_negative,
        pct_customer_service,
        ROUND(
            (COALESCE(pct_negative, 0) * 0.4)
            + (COALESCE(pct_customer_service, 0) * 0.3)
            + ((5 - COALESCE(avg_rating, 5)) / 5.0 * 100 * 0.3),
            1
        ) AS lead_score
    FROM {{ ref('int_trustpilot__domain_metrics') }}
    WHERE status = 'page exists'
)

SELECT
    *,
    CASE
        WHEN lead_score >= 30 THEN 'hot'
        WHEN lead_score >= 15 THEN 'warm'
        ELSE 'cold'
    END AS outreach_priority
FROM scored
ORDER BY lead_score DESC
