{{ config(materialized='view') }}

SELECT
    TRIM(domain)                        AS domain,
    TRIM(ecommerce_platform)            AS ecommerce_platform,
    TRIM(helpdesk)                      AS helpdesk,
    TRIM(technologies_app_partners)     AS technologies_app_partners,
    TRIM(estimated_gmv_band)            AS estimated_gmv_band,
    TRIM(status)                        AS status,
    CAST(review_count AS INT64)         AS review_count

FROM {{ source('trustpilot', 'leads_enriched') }}
QUALIFY ROW_NUMBER() OVER (PARTITION BY TRIM(domain) ORDER BY CAST(review_count AS INT64) DESC) = 1
