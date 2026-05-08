{{ config(materialized='view') }}

SELECT
    domain,
    TRIM(reviewer_name)     AS reviewer_name,
    TRIM(review_title)      AS review_title,
    TRIM(review_text)       AS review_text,
    CAST(star_rating AS INT64)          AS star_rating,
    CAST(date_published AS DATE)        AS date_published,
    CAST(company_replied AS BOOLEAN)    AS company_replied,
    sentiment,
    CASE
        WHEN main_category IN (
            'shipping', 'product_quality', 'customer_service',
            'pricing', 'returns', 'packaging', 'website_experience', 'other'
        ) THEN main_category
        ELSE 'other'
    END                         AS main_category,
    key_pain_point,
    actionable_insight

FROM {{ source('trustpilot', 'review_analysis') }}

QUALIFY ROW_NUMBER() OVER (
    PARTITION BY domain, COALESCE(TRIM(reviewer_name), ''), date_published
    ORDER BY sentiment
) = 1
