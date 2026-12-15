-- Step 5.6.8.1: Fact Table Structure Validation
SELECT
    TABLE_NAME AS fact_table,
    COUNT(*) AS total_columns,
    SUM(CASE
        WHEN COLUMN_KEY = 'PRI'
        THEN 1 ELSE 0
    END) AS primary_key_columns,
    SUM(CASE
        WHEN IS_NULLABLE = 'YES'
        THEN 1 ELSE 0
    END) AS nullable_columns,
    SUM(CASE
        WHEN IS_NULLABLE = 'NO'
        THEN 1 ELSE 0
    END) AS not_null_columns
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = 'ecommerce_analytics_model'
AND TABLE_NAME IN (
    'fact_sales',
    'fact_orders',
    'fact_payments',
    'fact_reviews'
)
GROUP BY TABLE_NAME
ORDER BY TABLE_NAME;

-- Step 5.6.8.2: Foreign Key Relationship Validation

SELECT
    TABLE_NAME AS fact_table,
    CONSTRAINT_NAME AS foreign_key_name,
    COLUMN_NAME AS foreign_key_column,
    REFERENCED_TABLE_NAME AS dimension_table,
    REFERENCED_COLUMN_NAME AS dimension_key
FROM information_schema.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'ecommerce_analytics_model'
AND REFERENCED_TABLE_NAME IS NOT NULL
ORDER BY TABLE_NAME, CONSTRAINT_NAME;

-- Step 5.6.8.3: Analytical Constraint Summary

SELECT
    CONSTRAINT_TYPE AS constraint_type,
    COUNT(*) AS total_constraints
FROM information_schema.TABLE_CONSTRAINTS
WHERE TABLE_SCHEMA = 'ecommerce_analytics_model'
AND CONSTRAINT_TYPE IN (
    'PRIMARY KEY',
    'FOREIGN KEY'
)
GROUP BY CONSTRAINT_TYPE;

-- Step 5.6.8.4: Fact Table Pre-Insertion Validation

SELECT 'fact_sales' AS table_name,
       COUNT(*) AS record_count
FROM ecommerce_analytics_model.fact_sales
UNION ALL
SELECT 'fact_orders', COUNT(*)
FROM ecommerce_analytics_model.fact_orders
UNION ALL
SELECT 'fact_payments', COUNT(*)
FROM ecommerce_analytics_model.fact_payments
UNION ALL
SELECT 'fact_reviews', COUNT(*)
FROM ecommerce_analytics_model.fact_reviews;