{{ config(materialized='view') }}

WITH leads AS (
    SELECT * FROM {{ ref('stg_trustpilot__leads') }}
),

analysis_agg AS (
    SELECT
        domain,
        COUNT(*)                                                                    AS analysed_review_count,
        ROUND(AVG(star_rating), 2)                                                  AS avg_rating,
        ROUND(COUNTIF(sentiment = 'positive') * 100.0 / COUNT(*), 1)               AS pct_positive,
        ROUND(COUNTIF(sentiment = 'neutral') * 100.0 / COUNT(*), 1)                AS pct_neutral,
        ROUND(COUNTIF(sentiment = 'negative') * 100.0 / COUNT(*), 1)               AS pct_negative,
        ROUND(COUNTIF(main_category = 'customer_service') * 100.0 / COUNT(*), 1)   AS pct_customer_service
    FROM {{ ref('stg_trustpilot__review_analysis') }}
    GROUP BY domain
)

SELECT
    l.domain,
    l.ecommerce_platform,
    l.helpdesk,
    l.estimated_gmv_band,
    l.technologies_app_partners,
    l.status,
    l.review_count              AS total_review_count,
    a.analysed_review_count,
    a.avg_rating,
    a.pct_positive,
    a.pct_neutral,
    a.pct_negative,
    a.pct_customer_service

FROM leads l
LEFT JOIN analysis_agg a ON l.domain = a.domain
