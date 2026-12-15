-- Phase 9: Data Modelling
-- Table Relationships and Cardinality Analysis

USE ecommerce_analytics;
SELECT DATABASE() AS active_database;

-- Step 2.2: Identify foreign key relationships

SELECT
    CONSTRAINT_NAME AS relationship_name,
    REFERENCED_TABLE_NAME AS parent_table,
    REFERENCED_COLUMN_NAME AS parent_key,
    TABLE_NAME AS child_table,
    COLUMN_NAME AS foreign_key
FROM information_schema.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'ecommerce_analytics'
    AND REFERENCED_TABLE_NAME IS NOT NULL
ORDER BY parent_table, child_table;

-- Step 2.3: Customer and Order Cardinality

SELECT
    COUNT(*) AS total_orders,
    COUNT(DISTINCT order_id) AS unique_orders,
    COUNT(DISTINCT customer_id) AS unique_customer_ids,
    COUNT(*) - COUNT(DISTINCT customer_id)
        AS repeated_customer_ids
FROM orders;

-- Step 2.4: Actual Customer Relationship Analysis

SELECT
    COUNT(*) AS total_unique_customers,
    SUM(CASE WHEN total_orders = 1
        THEN 1 ELSE 0 END) AS single_order_customers,
    SUM(CASE WHEN total_orders > 1
        THEN 1 ELSE 0 END) AS repeat_customers,
    MAX(total_orders) AS maximum_orders_per_customer
FROM (
    SELECT
        c.customer_unique_id,
        COUNT(o.order_id) AS total_orders
    FROM customers c
    INNER JOIN orders o
        ON c.customer_id = o.customer_id
    GROUP BY c.customer_unique_id
) AS customer_order_summary;


-- Step 2.5: Orders and Order Items Cardinality

SELECT
    COUNT(*) AS total_orders,
    SUM(CASE WHEN item_count = 0
        THEN 1 ELSE 0 END) AS orders_without_items,
    SUM(CASE WHEN item_count = 1
        THEN 1 ELSE 0 END) AS single_item_orders,
    SUM(CASE WHEN item_count > 1
        THEN 1 ELSE 0 END) AS multiple_item_orders,
    SUM(item_count) AS total_order_items,
    MAX(item_count) AS maximum_items_per_order,
    ROUND(AVG(item_count), 2) AS average_items_per_order
FROM (
    SELECT
        o.order_id,
        COUNT(oi.order_item_id) AS item_count
    FROM orders o
    LEFT JOIN order_items oi
        ON o.order_id = oi.order_id
    GROUP BY o.order_id
) AS order_item_summary;


-- Step 2.6: Orders and Payments Cardinality

SELECT
    COUNT(*) AS total_orders,
    SUM(CASE WHEN payment_count = 0
        THEN 1 ELSE 0 END) AS orders_without_payments,
    SUM(CASE WHEN payment_count = 1
        THEN 1 ELSE 0 END) AS single_payment_orders,
    SUM(CASE WHEN payment_count > 1
        THEN 1 ELSE 0 END) AS multiple_payment_orders,
    SUM(payment_count) AS total_payment_records,
    MAX(payment_count) AS maximum_payments_per_order,
    ROUND(AVG(payment_count), 2)
        AS average_payments_per_order
FROM (
    SELECT
        o.order_id,
        COUNT(p.payment_sequential) AS payment_count
    FROM orders o
    LEFT JOIN order_payments p
        ON o.order_id = p.order_id
    GROUP BY o.order_id
) AS order_payment_summary;


-- Step 2.7: Orders and Reviews Cardinality

SELECT
    COUNT(*) AS total_orders,
    SUM(CASE WHEN review_count = 0
        THEN 1 ELSE 0 END) AS orders_without_reviews,
    SUM(CASE WHEN review_count = 1
        THEN 1 ELSE 0 END) AS single_review_orders,
    SUM(CASE WHEN review_count > 1
        THEN 1 ELSE 0 END) AS multiple_review_orders,
    SUM(review_count) AS total_review_records,
    MAX(review_count) AS maximum_reviews_per_order,
    ROUND(AVG(review_count), 2)
        AS average_reviews_per_order
FROM (
    SELECT
        o.order_id,
        COUNT(r.review_row_id) AS review_count
    FROM orders o
    LEFT JOIN order_reviews r
        ON o.order_id = r.order_id
    GROUP BY o.order_id
) AS order_review_summary;

-- Step 2.8: Products and Order Items Cardinality

SELECT
    COUNT(*) AS total_products,

    SUM(CASE WHEN item_count = 0
        THEN 1 ELSE 0 END) AS products_without_orders,

    SUM(CASE WHEN item_count = 1
        THEN 1 ELSE 0 END) AS single_item_products,

    SUM(CASE WHEN item_count > 1
        THEN 1 ELSE 0 END) AS multiple_item_products,

    SUM(item_count) AS total_order_items,

    MAX(item_count) AS maximum_items_per_product,

    ROUND(AVG(item_count), 2)
        AS average_items_per_product

FROM (
    SELECT
        p.product_id,
        COUNT(oi.order_item_id) AS item_count
    FROM products p
    LEFT JOIN order_items oi
        ON p.product_id = oi.product_id
    GROUP BY p.product_id
) AS product_item_summary;


-- Step 2.9: Sellers and Order Items Cardinality

SELECT
    COUNT(*) AS total_sellers,

    SUM(CASE WHEN item_count = 0
        THEN 1 ELSE 0 END) AS sellers_without_orders,

    SUM(CASE WHEN item_count = 1
        THEN 1 ELSE 0 END) AS single_item_sellers,

    SUM(CASE WHEN item_count > 1
        THEN 1 ELSE 0 END) AS multiple_item_sellers,

    SUM(item_count) AS total_order_items,

    MAX(item_count) AS maximum_items_per_seller,

    ROUND(AVG(item_count), 2)
        AS average_items_per_seller

FROM (
    SELECT
        s.seller_id,
        COUNT(oi.order_item_id) AS item_count
    FROM sellers s
    LEFT JOIN order_items oi
        ON s.seller_id = oi.seller_id
    GROUP BY s.seller_id
) AS seller_item_summary;


-- Step 2.10: Category and Products Cardinality

SELECT
    COUNT(*) AS total_categories,

    SUM(CASE WHEN product_count = 0
        THEN 1 ELSE 0 END) AS categories_without_products,

    SUM(CASE WHEN product_count = 1
        THEN 1 ELSE 0 END) AS single_product_categories,

    SUM(CASE WHEN product_count > 1
        THEN 1 ELSE 0 END) AS multiple_product_categories,

    SUM(product_count) AS total_products,

    MAX(product_count) AS maximum_products_per_category,

    ROUND(AVG(product_count), 2)
        AS average_products_per_category

FROM (
    SELECT
        ct.product_category_name,
        COUNT(p.product_id) AS product_count
    FROM category_translation ct
    LEFT JOIN products p
        ON ct.product_category_name = p.product_category_name
    GROUP BY ct.product_category_name
) AS category_product_summary;


-- Step 2.11: Geolocation and ZIP Code Cardinality

SELECT
    COUNT(*) AS total_unique_zip_codes,

    SUM(location_count) AS total_geolocation_records,

    SUM(CASE WHEN location_count = 1
        THEN 1 ELSE 0 END) AS single_location_zip_codes,

    SUM(CASE WHEN location_count > 1
        THEN 1 ELSE 0 END) AS multiple_location_zip_codes,

    MAX(location_count) AS maximum_records_per_zip,

    ROUND(AVG(location_count), 2)
        AS average_records_per_zip

FROM (
    SELECT
        geolocation_zip_code_prefix,
        COUNT(*) AS location_count
    FROM geolocation
    GROUP BY geolocation_zip_code_prefix
) AS zip_summary;


-- Step 2.12.1: Customer Geographical Coverage

SELECT
    COUNT(*) AS total_customer_records,

    COUNT(g.zip_code) AS matched_customers,

    COUNT(*) - COUNT(g.zip_code)
        AS unmatched_customers,

    ROUND(
        COUNT(g.zip_code) * 100.0 / COUNT(*), 2
    ) AS geographical_coverage_percentage

FROM customers c

LEFT JOIN (
    SELECT DISTINCT
        geolocation_zip_code_prefix AS zip_code
    FROM geolocation
) g
    ON c.customer_zip_code_prefix = g.zip_code;
    
    -- Step 2.12.2: Seller Geographical Coverage

SELECT
    COUNT(*) AS total_sellers,

    COUNT(g.zip_code) AS matched_sellers,

    COUNT(*) - COUNT(g.zip_code)
        AS unmatched_sellers,

    ROUND(
        COUNT(g.zip_code) * 100.0 / COUNT(*), 2
    ) AS geographical_coverage_percentage

FROM sellers s

LEFT JOIN (
    SELECT DISTINCT
        geolocation_zip_code_prefix AS zip_code
    FROM geolocation
) g
    ON s.seller_zip_code_prefix = g.zip_code;
    
    -- Step 2.13.1: Original Financial Totals

SELECT
    (SELECT COUNT(*) FROM order_items)
        AS total_order_items,

    (SELECT SUM(price) FROM order_items)
        AS original_product_value,

    (SELECT SUM(freight_value) FROM order_items)
        AS original_freight_value,

    (SELECT COUNT(*) FROM order_payments)
        AS total_payment_records,

    (SELECT SUM(payment_value) FROM order_payments)
        AS original_payment_value;
        
        
        -- Step 2.13.2: Join Duplication Analysis

SELECT
    COUNT(*) AS joined_records,

    COUNT(DISTINCT oi.order_id)
        AS unique_orders,

    SUM(oi.price)
        AS joined_product_value,

    SUM(oi.freight_value)
        AS joined_freight_value,

    SUM(p.payment_value)
        AS joined_payment_value

FROM order_items oi

INNER JOIN order_payments p
    ON oi.order_id = p.order_id;
    
    -- Step 2.13.3: Safe Order-Level Aggregation

WITH item_summary AS (
    SELECT
        order_id,
        SUM(price) AS product_value,
        SUM(freight_value) AS freight_value
    FROM order_items
    GROUP BY order_id
),

payment_summary AS (
    SELECT
        order_id,
        SUM(payment_value) AS payment_value
    FROM order_payments
    GROUP BY order_id
)

SELECT
    COUNT(*) AS total_orders,

    SUM(COALESCE(i.product_value, 0))
        AS validated_product_value,

    SUM(COALESCE(i.freight_value, 0))
        AS validated_freight_value,

    SUM(COALESCE(p.payment_value, 0))
        AS validated_payment_value

FROM orders o

LEFT JOIN item_summary i
    ON o.order_id = i.order_id

LEFT JOIN payment_summary p
    ON o.order_id = p.order_id;
    
    -- Step 2.14: Relationship and Cardinality Summary

SELECT
    REFERENCED_TABLE_NAME AS parent_table,
    REFERENCED_COLUMN_NAME AS parent_key,
    TABLE_NAME AS child_table,
    COLUMN_NAME AS foreign_key,
    'One-to-Many' AS schema_cardinality,
    'Active' AS relationship_status

FROM information_schema.KEY_COLUMN_USAGE

WHERE TABLE_SCHEMA = 'ecommerce_analytics'
    AND REFERENCED_TABLE_NAME IS NOT NULL

ORDER BY parent_table, child_table;