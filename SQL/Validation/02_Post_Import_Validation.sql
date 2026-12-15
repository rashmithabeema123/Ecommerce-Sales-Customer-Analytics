-- E-Commerce Sales & Customer Analytics Project
-- Post-Import Database Validation

USE ecommerce_analytics;
-- Validate individual table record counts
SELECT 'category_translation' AS table_name,
       COUNT(*) AS total_records
FROM category_translation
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

-- Validate total database records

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