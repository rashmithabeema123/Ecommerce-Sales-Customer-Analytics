-- Step 5.3.1: Create Analytical Database

CREATE DATABASE IF NOT EXISTS ecommerce_analytics_model
CHARACTER SET utf8mb4
COLLATE utf8mb4_0900_ai_ci;

-- Step 5.3.2: Select Analytical Database

USE ecommerce_analytics_model;
SELECT DATABASE() AS active_database;

-- Step 5.3.3: Validate Database Configuration

SELECT
    SCHEMA_NAME AS database_name,
    DEFAULT_CHARACTER_SET_NAME AS character_set,
    DEFAULT_COLLATION_NAME AS collation_name
FROM information_schema.SCHEMATA
WHERE SCHEMA_NAME IN (
    'ecommerce_analytics',
    'ecommerce_analytics_model'
)
ORDER BY SCHEMA_NAME;

-- Step 5.3.4: Verify Empty Analytical Database

SELECT
    COUNT(*) AS existing_tables,
    CASE
        WHEN COUNT(*) = 0 THEN 'Passed'
        ELSE 'Failed'
    END AS validation_status
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = 'ecommerce_analytics_model';
