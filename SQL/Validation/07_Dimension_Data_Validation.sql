-- Step 5.5.10.1: Dimension Record Count Validation
WITH dimension_counts AS (
    SELECT
        'dim_customer' AS table_name,
        99441 AS expected_records,
        COUNT(*) AS actual_records
    FROM ecommerce_analytics_model.dim_customer
    UNION ALL
    SELECT 'dim_product', 32951, COUNT(*)
    FROM ecommerce_analytics_model.dim_product
    UNION ALL
    SELECT 'dim_seller', 3095, COUNT(*)
    FROM ecommerce_analytics_model.dim_seller
    UNION ALL
    SELECT 'dim_date', 1096, COUNT(*)
    FROM ecommerce_analytics_model.dim_date
)
SELECT
    table_name,
    expected_records,
    actual_records,
    actual_records - expected_records AS difference,
    CASE
        WHEN actual_records = expected_records
        THEN 'Passed'
        ELSE 'Failed'
    END AS validation_status
FROM dimension_counts;

-- Step 5.5.10.2: Total Dimension Records

SELECT
    SUM(record_count) AS total_dimension_records,
    CASE
        WHEN SUM(record_count) = 136583
        THEN 'Passed'
        ELSE 'Failed'
    END AS validation_status
FROM (
    SELECT COUNT(*) AS record_count
    FROM ecommerce_analytics_model.dim_customer
    UNION ALL
    SELECT COUNT(*)
    FROM ecommerce_analytics_model.dim_product
    UNION ALL
    SELECT COUNT(*)
    FROM ecommerce_analytics_model.dim_seller
    UNION ALL
    SELECT COUNT(*)
    FROM ecommerce_analytics_model.dim_date
) AS dimension_totals;


-- Customer Source-to-Dimension Validation

SELECT
    COUNT(*) AS source_records,

    COUNT(d.customer_id) AS matched_records,

    SUM(
        CASE WHEN d.customer_id IS NULL
        THEN 1 ELSE 0 END
    ) AS missing_records,

    SUM(
        CASE
            WHEN d.customer_id IS NOT NULL
            AND NOT (
                s.customer_unique_id <=> d.customer_unique_id
                AND s.customer_city <=> d.customer_city
                AND s.customer_state <=> d.customer_state
                AND s.customer_zip_code_prefix
                    <=> d.customer_zip_code_prefix
            )
            THEN 1 ELSE 0
        END
    ) AS attribute_mismatches
FROM ecommerce_analytics.customers s
LEFT JOIN ecommerce_analytics_model.dim_customer d
    ON s.customer_id = d.customer_id;
    
    -- Product Source-to-Dimension Validation

SELECT
    COUNT(*) AS source_records,

    COUNT(d.product_id) AS matched_records,

    SUM(
        CASE WHEN d.product_id IS NULL
        THEN 1 ELSE 0 END
    ) AS missing_records,

    SUM(
        CASE
            WHEN d.product_id IS NOT NULL
            AND NOT (
                p.product_category_name
                    <=> d.product_category_name

                AND ct.product_category_name_english
                    <=> d.product_category_name_english

                AND p.product_weight_g
                    <=> d.product_weight_g

                AND p.product_length_cm
                    <=> d.product_length_cm

                AND p.product_height_cm
                    <=> d.product_height_cm

                AND p.product_width_cm
                    <=> d.product_width_cm
            )
            THEN 1 ELSE 0
        END
    ) AS attribute_mismatches
FROM ecommerce_analytics.products p
LEFT JOIN ecommerce_analytics.category_translation ct
    ON p.product_category_name =
       ct.product_category_name
LEFT JOIN ecommerce_analytics_model.dim_product d
    ON p.product_id = d.product_id;
    
    -- Seller Source-to-Dimension Validation

SELECT
    COUNT(*) AS source_records,

    COUNT(d.seller_id) AS matched_records,

    SUM(
        CASE WHEN d.seller_id IS NULL
        THEN 1 ELSE 0 END
    ) AS missing_records,

    SUM(
        CASE
            WHEN d.seller_id IS NOT NULL
            AND NOT (
                s.seller_city <=> d.seller_city
                AND s.seller_state <=> d.seller_state
                AND s.seller_zip_code_prefix
                    <=> d.seller_zip_code_prefix
            )
            THEN 1 ELSE 0
        END
    ) AS attribute_mismatches
FROM ecommerce_analytics.sellers s
LEFT JOIN ecommerce_analytics_model.dim_seller d
    ON s.seller_id = d.seller_id;
    
    -- Date Dimension Attribute Validation

SELECT
    COUNT(*) AS total_calendar_records,

    SUM(CASE
        WHEN `year` <> YEAR(`date`)
        THEN 1 ELSE 0
    END) AS year_mismatches,

    SUM(CASE
        WHEN `quarter` <> QUARTER(`date`)
        THEN 1 ELSE 0
    END) AS quarter_mismatches,

    SUM(CASE
        WHEN month_number <> MONTH(`date`)
        THEN 1 ELSE 0
    END) AS month_number_mismatches,

    SUM(CASE
        WHEN month_name <> MONTHNAME(`date`)
        THEN 1 ELSE 0
    END) AS month_name_mismatches,

    SUM(CASE
        WHEN week_number <> WEEK(`date`, 3)
        THEN 1 ELSE 0
    END) AS week_number_mismatches,

    SUM(CASE
        WHEN `day` <> DAY(`date`)
        THEN 1 ELSE 0
    END) AS day_mismatches,

    SUM(CASE
        WHEN day_name <> DAYNAME(`date`)
        THEN 1 ELSE 0
    END) AS day_name_mismatches

FROM ecommerce_analytics_model.dim_date;

-- Order Purchase Date Coverage Validation

SELECT
    COUNT(*) AS total_source_orders,

    COUNT(d.`date`) AS matched_orders,

    SUM(CASE
        WHEN d.`date` IS NULL
        THEN 1 ELSE 0
    END) AS unmatched_orders,

    COUNT(DISTINCT DATE(o.order_purchase_timestamp))
        AS distinct_order_dates,

    ROUND(
        COUNT(d.`date`) * 100.0 /
        NULLIF(COUNT(*), 0),
        2
    ) AS date_coverage_percentage

FROM ecommerce_analytics.orders o

LEFT JOIN ecommerce_analytics_model.dim_date d
    ON DATE(o.order_purchase_timestamp) = d.`date`;
    
    -- Consolidated Dimension Validation Summary

WITH dimension_validation AS (
    SELECT
        'dim_customer' AS dimension_table,
        99441 AS expected_records,
        COUNT(*) AS actual_records,
        COUNT(DISTINCT customer_id) AS unique_keys,
        COUNT(*) - COUNT(customer_id) AS null_keys
    FROM ecommerce_analytics_model.dim_customer
    UNION ALL
    SELECT
        'dim_product',
        32951,
        COUNT(*),
        COUNT(DISTINCT product_id),
        COUNT(*) - COUNT(product_id)
    FROM ecommerce_analytics_model.dim_product
    UNION ALL
    SELECT
        'dim_seller',
        3095,
        COUNT(*),
        COUNT(DISTINCT seller_id),
        COUNT(*) - COUNT(seller_id)
    FROM ecommerce_analytics_model.dim_seller
    UNION ALL
    SELECT
        'dim_date',
        1096,
        COUNT(*),
        COUNT(DISTINCT `date`),
        COUNT(*) - COUNT(`date`)
    FROM ecommerce_analytics_model.dim_date
)
SELECT
    dimension_table,
    expected_records,
    actual_records,
    unique_keys,
    actual_records - unique_keys AS duplicate_keys,
    null_keys,
    CASE
        WHEN expected_records = actual_records
        AND actual_records = unique_keys
        AND null_keys = 0
        THEN 'Passed'
        ELSE 'Failed'
    END AS validation_status
FROM dimension_validation;