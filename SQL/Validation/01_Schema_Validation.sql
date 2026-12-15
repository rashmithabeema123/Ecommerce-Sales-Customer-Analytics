-- Project: E-Commerce Sales & Customer Analytics
-- Phase: Database Development
-- Purpose: Database Schema Validation

USE ecommerce_analytics;

SELECT DATABASE() AS active_database;

SHOW TABLES;

-- Validate total number of tables

SELECT COUNT(*) AS total_tables
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = 'ecommerce_analytics'
AND TABLE_TYPE = 'BASE TABLE';

-- Validate column count for each table

SELECT
    TABLE_NAME,
    COUNT(*) AS total_columns
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = 'ecommerce_analytics'
GROUP BY TABLE_NAME
ORDER BY TABLE_NAME;

-- Validate total database columns

SELECT COUNT(*) AS total_database_columns
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = 'ecommerce_analytics';

-- Validate SQL column data types

SELECT
    TABLE_NAME,
    COLUMN_NAME,
    DATA_TYPE,
    COLUMN_TYPE,
    IS_NULLABLE,
    COLUMN_KEY,
    EXTRA
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = 'ecommerce_analytics'
ORDER BY TABLE_NAME, ORDINAL_POSITION;

-- Validate data type distribution

SELECT
    DATA_TYPE,
    COUNT(*) AS total_columns
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = 'ecommerce_analytics'
GROUP BY DATA_TYPE
ORDER BY DATA_TYPE;

-- Validate nullable and non-nullable columns

SELECT
    IS_NULLABLE,
    COUNT(*) AS total_columns
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = 'ecommerce_analytics'
GROUP BY IS_NULLABLE;

-- Identify columns allowing NULL values

SELECT
    TABLE_NAME,
    COLUMN_NAME,
    COLUMN_TYPE
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = 'ecommerce_analytics'
AND IS_NULLABLE = 'YES'
ORDER BY TABLE_NAME, ORDINAL_POSITION;

-- Validate primary keys

SELECT
    TABLE_NAME,
    COLUMN_NAME,
    CONSTRAINT_NAME,
    ORDINAL_POSITION
FROM information_schema.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'ecommerce_analytics'
AND CONSTRAINT_NAME = 'PRIMARY'
ORDER BY TABLE_NAME, ORDINAL_POSITION;

-- Verify tables containing primary keys

SELECT
    COUNT(DISTINCT TABLE_NAME) AS tables_with_primary_key,
    COUNT(*) AS total_primary_key_columns
FROM information_schema.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'ecommerce_analytics'
AND CONSTRAINT_NAME = 'PRIMARY';

-- Identify composite primary keys

SELECT
    TABLE_NAME,
    GROUP_CONCAT(
        COLUMN_NAME
        ORDER BY ORDINAL_POSITION
        SEPARATOR ', '
    ) AS primary_key_columns,
    COUNT(*) AS column_count
FROM information_schema.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'ecommerce_analytics'
AND CONSTRAINT_NAME = 'PRIMARY'
GROUP BY TABLE_NAME
HAVING COUNT(*) > 1;

-- Verify automatically generated primary keys

SELECT
    TABLE_NAME,
    COLUMN_NAME,
    COLUMN_TYPE,
    COLUMN_KEY,
    EXTRA
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = 'ecommerce_analytics'
AND EXTRA LIKE '%auto_increment%'
ORDER BY TABLE_NAME;

-- Validate foreign key relationships

SELECT
    TABLE_NAME AS child_table,
    COLUMN_NAME AS foreign_key_column,
    REFERENCED_TABLE_NAME AS parent_table,
    REFERENCED_COLUMN_NAME AS parent_column,
    CONSTRAINT_NAME
FROM information_schema.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'ecommerce_analytics'
AND REFERENCED_TABLE_NAME IS NOT NULL
ORDER BY TABLE_NAME, CONSTRAINT_NAME;

-- Verify total foreign key constraints

SELECT
    COUNT(*) AS total_foreign_keys
FROM information_schema.REFERENTIAL_CONSTRAINTS
WHERE CONSTRAINT_SCHEMA = 'ecommerce_analytics';

-- Verify foreign key update and delete rules

SELECT
    TABLE_NAME,
    CONSTRAINT_NAME,
    REFERENCED_TABLE_NAME,
    UPDATE_RULE,
    DELETE_RULE
FROM information_schema.REFERENTIAL_CONSTRAINTS
WHERE CONSTRAINT_SCHEMA = 'ecommerce_analytics'
ORDER BY TABLE_NAME, CONSTRAINT_NAME;

-- Verify foreign key checks are enabled

SELECT
    @@GLOBAL.foreign_key_checks AS global_fk_checks,
    @@SESSION.foreign_key_checks AS session_fk_checks;
    
    -- Validate table storage engines

SELECT
    TABLE_NAME,
    ENGINE
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = 'ecommerce_analytics'
AND TABLE_TYPE = 'BASE TABLE'
ORDER BY TABLE_NAME;

-- Verify storage engine distribution

SELECT
    ENGINE,
    COUNT(*) AS total_tables
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = 'ecommerce_analytics'
AND TABLE_TYPE = 'BASE TABLE'
GROUP BY ENGINE;
    
    -- Verify database character set and collation

SELECT
    SCHEMA_NAME,
    DEFAULT_CHARACTER_SET_NAME,
    DEFAULT_COLLATION_NAME
FROM information_schema.SCHEMATA
WHERE SCHEMA_NAME = 'ecommerce_analytics';

-- Verify collation for all tables

SELECT
    TABLE_NAME,
    TABLE_COLLATION
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = 'ecommerce_analytics'
AND TABLE_TYPE = 'BASE TABLE'
ORDER BY TABLE_NAME;

-- Verify character sets of text columns

SELECT
    CHARACTER_SET_NAME,
    COLLATION_NAME,
    COUNT(*) AS total_columns
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = 'ecommerce_analytics'
AND CHARACTER_SET_NAME IS NOT NULL
GROUP BY CHARACTER_SET_NAME, COLLATION_NAME;

-- Validate record counts before importing

USE ecommerce_analytics;
SELECT 'category_translation' AS table_name,
COUNT(*) AS total_records FROM category_translation
UNION ALL
SELECT 'customers', COUNT(*) FROM customers
UNION ALL
SELECT 'sellers', COUNT(*) FROM sellers
UNION ALL
SELECT 'products', COUNT(*) FROM products
UNION ALL
SELECT 'orders', COUNT(*) FROM orders
UNION ALL
SELECT 'order_items', COUNT(*) FROM order_items
UNION ALL
SELECT 'order_payments', COUNT(*) FROM order_payments
UNION ALL
SELECT 'order_reviews', COUNT(*) FROM order_reviews
UNION ALL
SELECT 'geolocation', COUNT(*) FROM geolocation;

-- Verify total records before importing

SELECT
    (SELECT COUNT(*) FROM category_translation) +
    (SELECT COUNT(*) FROM customers) +
    (SELECT COUNT(*) FROM sellers) +
    (SELECT COUNT(*) FROM products) +
    (SELECT COUNT(*) FROM orders) +
    (SELECT COUNT(*) FROM order_items) +
    (SELECT COUNT(*) FROM order_payments) +
    (SELECT COUNT(*) FROM order_reviews) +
    (SELECT COUNT(*) FROM geolocation)
    AS total_database_records;
    
    USE ecommerce_analytics;
SELECT COUNT(*) AS total_records
FROM category_translation;
SELECT *
FROM category_translation
LIMIT 10;

USE ecommerce_analytics;
SELECT COUNT(*) AS total_records
FROM customers;
SELECT *
FROM customers
LIMIT 10;

    USE ecommerce_analytics;

SELECT COUNT(*) AS total_records
FROM sellers;

SELECT *
FROM sellers
LIMIT 10;

USE ecommerce_analytics;

SELECT COUNT(*) AS total_records
FROM products;

SELECT *
FROM products
LIMIT 10;

USE ecommerce_analytics;

SELECT COUNT(*) AS total_records
FROM orders;

SELECT *
FROM orders
LIMIT 10;

USE ecommerce_analytics;

SELECT COUNT(*) AS total_records
FROM order_items;

SELECT *
FROM order_items
LIMIT 10;

SELECT
    SUM(price) AS total_product_price,
    SUM(freight_value) AS total_freight_value
FROM order_items;


USE ecommerce_analytics;

SELECT COUNT(*) AS total_records
FROM order_payments;

SELECT *
FROM order_payments
LIMIT 10;

SELECT SUM(payment_value) AS total_payment_value
FROM order_payments;

SELECT
    payment_type,
    COUNT(*) AS total_records
FROM order_payments
GROUP BY payment_type
ORDER BY total_records DESC;

USE ecommerce_analytics;

SELECT COUNT(*) AS total_records
FROM order_reviews;

SELECT *
FROM order_reviews
LIMIT 10;

SELECT
    review_score,
    COUNT(*) AS total_reviews
FROM order_reviews
GROUP BY review_score
ORDER BY review_score;

SELECT
    COUNT(*) - COUNT(DISTINCT review_id)
        AS repeated_review_ids
FROM order_reviews;


USE ecommerce_analytics;

SELECT COUNT(*) AS total_records
FROM geolocation;

SELECT *
FROM geolocation
LIMIT 10;

SELECT
    geolocation_state,
    COUNT(*) AS total_records
FROM geolocation
GROUP BY geolocation_state
ORDER BY total_records DESC;

USE ecommerce_analytics;

SELECT 'category_translation' AS table_name,
       COUNT(*) AS total_records
FROM category_translation

UNION ALL

SELECT 'customers', COUNT(*)
FROM customers

UNION ALL

SELECT 'sellers', COUNT(*)
FROM sellers

UNION ALL

SELECT 'products', COUNT(*)
FROM products

UNION ALL

SELECT 'orders', COUNT(*)
FROM orders

UNION ALL

SELECT 'order_items', COUNT(*)
FROM order_items

UNION ALL

SELECT 'order_payments', COUNT(*)
FROM order_payments

UNION ALL

SELECT 'order_reviews', COUNT(*)
FROM order_reviews

UNION ALL

SELECT 'geolocation', COUNT(*)
FROM geolocation;

SELECT SUM(total_records) AS total_database_records
FROM (
    SELECT COUNT(*) AS total_records
    FROM category_translation
    UNION ALL
    SELECT COUNT(*) FROM customers
    UNION ALL
    SELECT COUNT(*) FROM sellers
    UNION ALL
    SELECT COUNT(*) FROM products
    UNION ALL
    SELECT COUNT(*) FROM orders
    UNION ALL
    SELECT COUNT(*) FROM order_items
    UNION ALL
    SELECT COUNT(*) FROM order_payments
    UNION ALL
    SELECT COUNT(*) FROM order_reviews
    UNION ALL
    SELECT COUNT(*) FROM geolocation
) AS database_counts;