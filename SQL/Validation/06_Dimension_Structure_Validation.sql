-- Step 5.4.8.1: Dimension Structure Validation
SELECT
    TABLE_NAME AS dimension_table,
    COUNT(*) AS total_columns,
    SUM(
        CASE WHEN COLUMN_KEY = 'PRI'
        THEN 1 ELSE 0 END
    ) AS primary_key_columns,
    SUM(
        CASE WHEN IS_NULLABLE = 'YES'
        THEN 1 ELSE 0 END
    ) AS nullable_columns,
    SUM(
        CASE WHEN IS_NULLABLE = 'NO'
        THEN 1 ELSE 0 END
    ) AS not_null_columns
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = 'ecommerce_analytics_model'
AND TABLE_NAME IN (
    'dim_customer',
    'dim_product',
    'dim_seller',
    'dim_date'
)
GROUP BY TABLE_NAME
ORDER BY TABLE_NAME;

-- Step 5.4.8.2: Dimension Record Count Validation
SELECT 'dim_customer' AS table_name,
       COUNT(*) AS record_count
FROM ecommerce_analytics_model.dim_customer
UNION ALL
SELECT 'dim_product', COUNT(*)
FROM ecommerce_analytics_model.dim_product
UNION ALL
SELECT 'dim_seller', COUNT(*)
FROM ecommerce_analytics_model.dim_seller
UNION ALL
SELECT 'dim_date', COUNT(*)
FROM ecommerce_analytics_model.dim_date;

