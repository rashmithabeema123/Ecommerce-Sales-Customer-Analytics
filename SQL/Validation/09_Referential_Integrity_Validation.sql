USE ecommerce_analytics_model;
SELECT
    TABLE_NAME AS table_name,
    GROUP_CONCAT(
        COLUMN_NAME
        ORDER BY ORDINAL_POSITION
    ) AS primary_key_columns
FROM information_schema.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'ecommerce_analytics_model'
AND CONSTRAINT_NAME = 'PRIMARY'
GROUP BY TABLE_NAME

-- Foreign Key Integrity Validation

SELECT 'Sales - Customer' AS relationship,
       COUNT(*) AS unmatched_records
FROM fact_sales f
LEFT JOIN dim_customer d
ON f.customer_id = d.customer_id
WHERE d.customer_id IS NULL

UNION ALL

SELECT 'Sales - Product', COUNT(*)
FROM fact_sales f
LEFT JOIN dim_product d
ON f.product_id = d.product_id
WHERE d.product_id IS NULL

UNION ALL

SELECT 'Sales - Seller', COUNT(*)
FROM fact_sales f
LEFT JOIN dim_seller d
ON f.seller_id = d.seller_id
WHERE d.seller_id IS NULL

UNION ALL

SELECT 'Sales - Date', COUNT(*)
FROM fact_sales f
LEFT JOIN dim_date d
ON f.purchase_date = d.`date`
WHERE d.`date` IS NULL

UNION ALL

SELECT 'Orders - Customer', COUNT(*)
FROM fact_orders f
LEFT JOIN dim_customer d
ON f.customer_id = d.customer_id
WHERE d.customer_id IS NULL

UNION ALL

SELECT 'Orders - Date', COUNT(*)
FROM fact_orders f
LEFT JOIN dim_date d
ON f.purchase_date = d.`date`
WHERE d.`date` IS NULL

UNION ALL

SELECT 'Payments - Customer', COUNT(*)
FROM fact_payments f
LEFT JOIN dim_customer d
ON f.customer_id = d.customer_id
WHERE d.customer_id IS NULL

UNION ALL

SELECT 'Payments - Date', COUNT(*)
FROM fact_payments f
LEFT JOIN dim_date d
ON f.purchase_date = d.`date`
WHERE d.`date` IS NULL

UNION ALL

SELECT 'Reviews - Customer', COUNT(*)
FROM fact_reviews f
LEFT JOIN dim_customer d
ON f.customer_id = d.customer_id
WHERE d.customer_id IS NULL

UNION ALL

SELECT 'Reviews - Date', COUNT(*)
FROM fact_reviews f
LEFT JOIN dim_date d
ON f.purchase_date = d.`date`
WHERE d.`date` IS NULL;

