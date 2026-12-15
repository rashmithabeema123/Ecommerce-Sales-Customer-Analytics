-- E-Commerce Sales & Customer Analytics Project
-- Database Index and Performance Validation
USE ecommerce_analytics;
SELECT DATABASE() AS active_database;

-- Identify all existing database indexes

SELECT
    TABLE_NAME,
    INDEX_NAME,
    COLUMN_NAME,
    NON_UNIQUE,
    SEQ_IN_INDEX,
    INDEX_TYPE,
    CARDINALITY
FROM information_schema.STATISTICS
WHERE TABLE_SCHEMA = 'ecommerce_analytics'
ORDER BY
    TABLE_NAME,
    INDEX_NAME,
    SEQ_IN_INDEX;
    
    -- Count indexes for each database table

SELECT
    TABLE_NAME,
    COUNT(DISTINCT INDEX_NAME)
        AS total_indexes,
    COUNT(DISTINCT CASE
        WHEN NON_UNIQUE = 0
        THEN INDEX_NAME
    END) AS unique_indexes,
    COUNT(DISTINCT CASE
        WHEN NON_UNIQUE = 1
        THEN INDEX_NAME
    END) AS non_unique_indexes
FROM information_schema.STATISTICS
WHERE TABLE_SCHEMA = 'ecommerce_analytics'
GROUP BY TABLE_NAME
ORDER BY TABLE_NAME;

-- Validate overall index inventory

SELECT
    COUNT(DISTINCT TABLE_NAME)
        AS indexed_tables,
    COUNT(DISTINCT TABLE_NAME, INDEX_NAME)
        AS total_indexes,
    COUNT(DISTINCT CASE
        WHEN INDEX_NAME = 'PRIMARY'
        THEN TABLE_NAME
 END) AS primary_key_indexes
FROM information_schema.STATISTICS
WHERE TABLE_SCHEMA = 'ecommerce_analytics';

-- Analyze order status filtering performance

EXPLAIN
SELECT
    order_id,
    customer_id,
    order_status,
    order_purchase_timestamp
FROM orders
WHERE order_status = 'delivered'; 

-- Analyze monthly order filtering

EXPLAIN
SELECT
    order_id,
    order_status,
    order_purchase_timestamp
FROM orders
WHERE order_purchase_timestamp >= '2018-01-01'
  AND order_purchase_timestamp < '2018-02-01';
  
  -- Analyze customer and order join performance

EXPLAIN
SELECT
    o.order_id,
    c.customer_unique_id,
    c.customer_city,
    c.customer_state,
    o.order_status
FROM orders o
INNER JOIN customers c
    ON o.customer_id = c.customer_id
WHERE c.customer_state = 'SP';

-- Analyze product sales join performance

EXPLAIN
SELECT
    p.product_category_name,
    COUNT(*) AS total_items,
    SUM(i.price) AS total_sales
FROM order_items i
INNER JOIN products p
    ON i.product_id = p.product_id
GROUP BY p.product_category_name;

-- Measure actual date filtering performance

EXPLAIN ANALYZE
SELECT
    order_id,
    order_status,
    order_purchase_timestamp
FROM orders
WHERE order_purchase_timestamp >= '2018-01-01'
  AND order_purchase_timestamp < '2018-02-01';
  
  -- Baseline Test 1: Monthly order filtering

SELECT
    order_id,
    order_status,
    order_purchase_timestamp
FROM orders
WHERE order_purchase_timestamp >= '2018-01-01'
  AND order_purchase_timestamp < '2018-02-01';
  
  -- Baseline Test 2: Order status filtering

SELECT
    order_id,
    customer_id,
    order_status
FROM orders
WHERE order_status = 'canceled';

-- Baseline Test 3: Customer state filtering

SELECT
    customer_id,
    customer_unique_id,
    customer_city,
    customer_state
FROM customers
WHERE customer_state = 'RJ';

-- Baseline Test 4: Date and status filtering

SELECT
    order_id,
    customer_id,
    order_status,
    order_purchase_timestamp
FROM orders
WHERE order_status = 'delivered'
  AND order_purchase_timestamp >= '2018-01-01'
  AND order_purchase_timestamp < '2018-02-01';
  
  -- Check existing indexes before optimization

SHOW INDEX FROM orders;
SHOW INDEX FROM customers;

-- Index for date-based order analysis

CREATE INDEX idx_orders_purchase_date
ON orders (order_purchase_timestamp);

-- Composite index for order status and date filtering

CREATE INDEX idx_orders_status_date
ON orders (
    order_status,
    order_purchase_timestamp
);

-- Index for geographical customer analysis

CREATE INDEX idx_customers_state
ON customers (customer_state);

-- Validate newly created indexes

SELECT
    TABLE_NAME,
    INDEX_NAME,
    COLUMN_NAME,
    SEQ_IN_INDEX,
    INDEX_TYPE
FROM information_schema.STATISTICS
WHERE TABLE_SCHEMA = 'ecommerce_analytics'
AND INDEX_NAME IN (
    'idx_orders_purchase_date',
    'idx_orders_status_date',
    'idx_customers_state'
)
ORDER BY
    TABLE_NAME,
    INDEX_NAME,
    SEQ_IN_INDEX;
    
    SELECT
    COUNT(DISTINCT TABLE_NAME)
        AS indexed_tables,
    COUNT(DISTINCT TABLE_NAME, INDEX_NAME)
        AS total_indexes,
    COUNT(DISTINCT CASE
        WHEN INDEX_NAME = 'PRIMARY'
        THEN TABLE_NAME
    END) AS primary_key_indexes
FROM information_schema.STATISTICS
WHERE TABLE_SCHEMA = 'ecommerce_analytics';

-- Verify record counts after index creation

SELECT
    'orders' AS table_name,
    COUNT(*) AS total_records
FROM orders
UNION ALL
SELECT
    'customers',
    COUNT(*)
FROM customers;

-- Post-optimization Test 1: Monthly order filtering

EXPLAIN
SELECT
    order_id,
    order_status,
    order_purchase_timestamp
FROM orders
WHERE order_purchase_timestamp >= '2018-01-01'
  AND order_purchase_timestamp < '2018-02-01';
  
  
-- Post-optimization Test 2: Order status filtering

EXPLAIN
SELECT
    order_id,
    customer_id,
    order_status
FROM orders
WHERE order_status = 'canceled';

-- Post-optimization Test 3: Customer state filtering

EXPLAIN
SELECT
    customer_id,
    customer_unique_id,
    customer_city,
    customer_state
FROM customers
WHERE customer_state = 'RJ';

-- Post-optimization Test 4: Date and status filtering

EXPLAIN
SELECT
    order_id,
    customer_id,
    order_status,
    order_purchase_timestamp
FROM orders
WHERE order_status = 'delivered'
  AND order_purchase_timestamp >= '2018-01-01'
  AND order_purchase_timestamp < '2018-02-01';
  
  -- Measure actual performance after indexing

EXPLAIN ANALYZE
SELECT
    order_id,
    order_status,
    order_purchase_timestamp
FROM orders
WHERE order_purchase_timestamp >= '2018-01-01'
  AND order_purchase_timestamp < '2018-02-01';
  
  -- Simulated baseline without new order indexes

EXPLAIN ANALYZE
SELECT
    order_id,
    order_status,
    order_purchase_timestamp
FROM orders

IGNORE INDEX (
    idx_orders_purchase_date,
    idx_orders_status_date
)

WHERE order_purchase_timestamp >= '2018-01-01'
  AND order_purchase_timestamp < '2018-02-01';
  