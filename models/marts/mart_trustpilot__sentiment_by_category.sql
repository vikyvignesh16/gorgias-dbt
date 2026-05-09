{{ config(materialized='table') }}

SELECT
    main_category,
    COUNT(*)                                                            AS total_reviews,
    ROUND(COUNTIF(sentiment = 'positive') * 100.0 / COUNT(*), 1)      AS pct_positive,
    ROUND(COUNTIF(sentiment = 'neutral') * 100.0 / COUNT(*), 1)       AS pct_neutral,
    ROUND(COUNTIF(sentiment = 'negative') * 100.0 / COUNT(*), 1)      AS pct_negative,
    ROUND(AVG(star_rating), 2)                                         AS avg_star_rating

FROM {{ ref('stg_trustpilot__review_analysis') }}

GROUP BY 1
ORDER BY total_reviews DESC
