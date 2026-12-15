-- Step 5.2.1: Verify MySQL Environment

SELECT
    VERSION() AS mysql_version,
    DATABASE() AS active_database,
    @@hostname AS server_name,
    @@port AS server_port,
    @@session.sql_mode AS sql_mode,
    @@session.innodb_strict_mode AS strict_mode,
    @@session.foreign_key_checks AS foreign_key_checks,
    @@character_set_server AS character_set,
    @@collation_server AS server_collation;
    
    -- Step 5.2.2: Check Database Availability

SELECT
    SCHEMA_NAME AS database_name,
    DEFAULT_CHARACTER_SET_NAME AS character_set,
    DEFAULT_COLLATION_NAME AS collation_name
FROM information_schema.SCHEMATA
WHERE SCHEMA_NAME IN (
    'ecommerce_analytics',
    'ecommerce_analytics_model'
);

-- Step 5.2.3: Source Database Integrity Verification

SELECT 'category_translation' AS table_name,
       COUNT(*) AS record_count
FROM ecommerce_analytics.category_translation
UNION ALL
SELECT 'customers', COUNT(*)
FROM ecommerce_analytics.customers
UNION ALL
SELECT 'sellers', COUNT(*)
FROM ecommerce_analytics.sellers
UNION ALL
SELECT 'products', COUNT(*)
FROM ecommerce_analytics.products
UNION ALL
SELECT 'orders', COUNT(*)
FROM ecommerce_analytics.orders
UNION ALL
SELECT 'order_items', COUNT(*)
FROM ecommerce_analytics.order_items
UNION ALL
SELECT 'order_payments', COUNT(*)
FROM ecommerce_analytics.order_payments
UNION ALL
SELECT 'order_reviews', COUNT(*)
FROM ecommerce_analytics.order_reviews
UNION ALL
SELECT 'geolocation', COUNT(*)
FROM ecommerce_analytics.geolocation;

-- Step 5.2.4.1: Source Financial Integrity

SELECT
    (SELECT COUNT(*)
     FROM ecommerce_analytics.order_items)
     AS total_order_items,
    (SELECT SUM(price)
     FROM ecommerce_analytics.order_items)
     AS total_product_value,
    (SELECT SUM(freight_value)
     FROM ecommerce_analytics.order_items)
     AS total_freight_value,
    (SELECT SUM(price + freight_value)
     FROM ecommerce_analytics.order_items)
     AS total_item_value,
    (SELECT COUNT(*)
     FROM ecommerce_analytics.order_payments)
     AS total_payment_records,
    (SELECT SUM(payment_value)
     FROM ecommerce_analytics.order_payments)
     AS total_payment_value;
     
     
     -- Step 5.2.4.2: Financial Reconciliation Difference

SELECT
    financials.total_item_value,
    financials.total_payment_value,
    ROUND(
        financials.total_payment_value -
        financials.total_item_value,
        2
    ) AS financial_difference
FROM (
    SELECT
        (SELECT SUM(price + freight_value)
         FROM ecommerce_analytics.order_items)
         AS total_item_value,
        (SELECT SUM(payment_value)
         FROM ecommerce_analytics.order_payments)
         AS total_payment_value
) AS financials;

-- Step 5.2.5.1: Pre-Implementation Safety Checks

SELECT
    'Source Database Exists' AS validation_check,
    CASE
        WHEN COUNT(*) = 1 THEN 'Passed'
        ELSE 'Failed'
    END AS validation_status
FROM information_schema.SCHEMATA
WHERE SCHEMA_NAME = 'ecommerce_analytics'

UNION ALL

SELECT
    'Source Table Count',
    CASE
        WHEN COUNT(*) = 9 THEN 'Passed'
        ELSE 'Failed'
    END
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = 'ecommerce_analytics'
AND TABLE_TYPE = 'BASE TABLE'

UNION ALL

SELECT
    'Analytical Database Not Yet Created',
    CASE
        WHEN COUNT(*) = 0 THEN 'Passed'
        ELSE 'Failed'
    END
FROM information_schema.SCHEMATA
WHERE SCHEMA_NAME = 'ecommerce_analytics_model'

UNION ALL

SELECT
    'InnoDB Strict Mode Enabled',
    CASE
        WHEN @@session.innodb_strict_mode = 1
        THEN 'Passed'
        ELSE 'Failed'
    END

UNION ALL

SELECT
    'SQL Strict Mode Enabled',
    CASE
        WHEN FIND_IN_SET(
            'STRICT_TRANS_TABLES',
            @@session.sql_mode
        ) > 0
        OR FIND_IN_SET(
            'STRICT_ALL_TABLES',
            @@session.sql_mode
        ) > 0
        THEN 'Passed'
        ELSE 'Failed'
    END

UNION ALL

SELECT
    'Foreign Key Checks Enabled',
    CASE
        WHEN @@session.foreign_key_checks = 1
        THEN 'Passed'
        ELSE 'Failed'
    END

UNION ALL

SELECT
    'UTF8MB4 Character Set',
    CASE
        WHEN DEFAULT_CHARACTER_SET_NAME = 'utf8mb4'
        THEN 'Passed'
        ELSE 'Failed'
    END
FROM information_schema.SCHEMATA
WHERE SCHEMA_NAME = 'ecommerce_analytics'

UNION ALL

SELECT
    'Source Tables Use InnoDB',
    CASE
        WHEN COUNT(*) = 9 THEN 'Passed'
        ELSE 'Failed'
    END
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = 'ecommerce_analytics'
AND TABLE_TYPE = 'BASE TABLE'
AND ENGINE = 'InnoDB';

