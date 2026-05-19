{{ config(materialized='view') }}

SELECT
    domain,
    TRIM(reviewer_name)                                                 AS reviewer_name,
    TRIM(review_title)                                                  AS review_title,
    TRIM(review_text)                                                   AS review_text,
    CAST(star_rating AS INT64)                                          AS star_rating,
    CAST(date_published AS DATE)                                        AS date_published,
    CAST(company_replied AS BOOLEAN)                                    AS company_replied,
    COALESCE(CHAR_LENGTH(TRIM(review_text)), 0)                         AS review_length,
    CASE WHEN TRIM(reviewer_name) = 'Guest' THEN TRUE ELSE FALSE END    AS is_anonymous

FROM {{ source('trustpilot', 'reviews') }}

QUALIFY ROW_NUMBER() OVER (
    PARTITION BY
        domain,
        COALESCE(TRIM(reviewer_name), ''),
        CAST(date_published AS STRING),
        COALESCE(TRIM(review_text), '')
    ORDER BY review_title
) = 1
