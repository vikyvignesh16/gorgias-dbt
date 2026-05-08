{{ config(materialized='table') }}

SELECT
    domain,
    COUNT(*)                                                                AS total_reviews,
    ROUND(AVG(star_rating), 2)                                              AS avg_rating,
    COUNTIF(star_rating = 5)                                                AS total_5_star,
    COUNTIF(star_rating = 1)                                                AS total_1_star,
    ROUND(COUNTIF(star_rating = 5) * 100.0 / COUNT(*), 1)                  AS pct_5_star,
    ROUND(COUNTIF(star_rating = 1) * 100.0 / COUNT(*), 1)                  AS pct_1_star,
    COUNTIF(company_replied = TRUE)                                         AS total_company_replies,
    ROUND(COUNTIF(company_replied = TRUE) * 100.0 / COUNT(*), 1)           AS pct_company_replied,
    MIN(date_published)                                                     AS earliest_review,
    MAX(date_published)                                                     AS latest_review,
    COUNTIF(is_anonymous = TRUE)                                            AS anonymous_reviews

FROM {{ ref('stg_trustpilot__reviews') }}

GROUP BY domain
ORDER BY total_reviews DESC
