USE ecommerce_analytics_model;
SELECT DATABASE() AS active_database;

-- Fact Table Pre-Population Validation

SELECT
    'fact_sales' AS fact_table,
    (SELECT COUNT(*) FROM
        ecommerce_analytics.order_items) AS source_records,
    (SELECT COUNT(*) FROM
        ecommerce_analytics_model.fact_sales) AS destination_records
UNION ALL
SELECT
    'fact_orders',
    (SELECT COUNT(*) FROM ecommerce_analytics.orders),
    (SELECT COUNT(*) FROM ecommerce_analytics_model.fact_orders)
UNION ALL
SELECT
    'fact_payments',
    (SELECT COUNT(*) FROM ecommerce_analytics.order_payments),
    (SELECT COUNT(*) FROM ecommerce_analytics_model.fact_payments)
UNION ALL
SELECT
    'fact_reviews',
    (SELECT COUNT(*) FROM ecommerce_analytics.order_reviews),
    (SELECT COUNT(*) FROM ecommerce_analytics_model.fact_reviews);
    
    -- Populate Sales Fact Table

INSERT INTO ecommerce_analytics_model.fact_sales (

    order_id,
    order_item_id,
    customer_id,
    product_id,
    seller_id,
    purchase_date,
    order_status,
    shipping_limit_date,
    price,
    freight_value,
    total_item_value,
    item_quantity

)

SELECT

    oi.order_id,
    oi.order_item_id,
    o.customer_id,
    oi.product_id,
    oi.seller_id,
    DATE(o.order_purchase_timestamp),
    o.order_status,
    oi.shipping_limit_date,
    oi.price,
    oi.freight_value,
    oi.price + oi.freight_value,
    1 AS item_quantity

FROM ecommerce_analytics.order_items oi

INNER JOIN ecommerce_analytics.orders o
    ON oi.order_id = o.order_id;
    
    
    -- Sales Fact Table Validation

SELECT
    COUNT(*) AS total_records,
    COUNT(DISTINCT order_id) AS unique_orders,
    SUM(price) AS total_product_value,
    SUM(freight_value) AS total_freight_value,
    SUM(total_item_value) AS total_item_value,
    SUM(item_quantity) AS total_item_quantity

FROM ecommerce_analytics_model.fact_sales;

-- Orders Fact Pre-Population Validation

SELECT
    (SELECT COUNT(*)
     FROM ecommerce_analytics.orders)
        AS source_records,
    (SELECT COUNT(*)
     FROM ecommerce_analytics_model.fact_orders)
        AS destination_records;
        
        -- Populate Orders Fact Table

INSERT INTO ecommerce_analytics_model.fact_orders (

    order_id,
    customer_id,
    purchase_date,
    order_status,
    order_purchase_timestamp,
    order_approved_at,
    order_delivered_carrier_date,
    order_delivered_customer_date,
    order_estimated_delivery_date,
    date_quality_flag,
    delivery_duration_days,
    delivery_delay_days,
    delivery_status,
    order_count

)

WITH order_data AS (

    SELECT
        o.*,

        CASE
            WHEN order_status = 'delivered'
            AND date_quality_flag = 'Valid'
            AND order_delivered_customer_date IS NOT NULL
            AND order_purchase_timestamp IS NOT NULL
            AND order_estimated_delivery_date IS NOT NULL
            AND order_delivered_customer_date
                >= order_purchase_timestamp
            THEN 1
            ELSE 0
        END AS valid_delivery

    FROM ecommerce_analytics.orders o

)

SELECT

    order_id,
    customer_id,
    DATE(order_purchase_timestamp),
    order_status,
    order_purchase_timestamp,
    order_approved_at,
    order_delivered_carrier_date,
    order_delivered_customer_date,
    order_estimated_delivery_date,
    date_quality_flag,

    CASE
        WHEN valid_delivery = 1
        THEN ROUND(
            TIMESTAMPDIFF(
                SECOND,
                order_purchase_timestamp,
                order_delivered_customer_date
            ) / 86400.0,
            2
        )
        ELSE NULL
    END AS delivery_duration_days,

    CASE
        WHEN valid_delivery = 1
        THEN DATEDIFF(
            order_delivered_customer_date,
            order_estimated_delivery_date
        )
        ELSE NULL
    END AS delivery_delay_days,

    CASE
        WHEN order_status <> 'delivered'
            THEN 'Not Delivered'

        WHEN valid_delivery = 0
            THEN 'Unknown'

        WHEN DATEDIFF(
            order_delivered_customer_date,
            order_estimated_delivery_date
        ) <= 0
            THEN 'On Time'

        ELSE 'Late'

    END AS delivery_status,

    1 AS order_count

FROM order_data;

-- Orders Fact Record Validation

SELECT
    COUNT(*) AS total_records,

    COUNT(DISTINCT order_id) AS unique_orders,

    COUNT(*) - COUNT(DISTINCT order_id)
        AS duplicate_orders,

    SUM(order_count) AS total_order_count,

    COUNT(DISTINCT customer_id)
        AS distinct_customer_ids,

    SUM(CASE
        WHEN delivery_duration_days < 0
        THEN 1 ELSE 0
    END) AS negative_delivery_duration

FROM ecommerce_analytics_model.fact_orders;


-- Delivery Status Distribution
SELECT
    delivery_status,
    COUNT(*) AS total_orders,
    ROUND(
        COUNT(*) * 100.0 /
        (SELECT COUNT(*)
         FROM ecommerce_analytics_model.fact_orders),
        2
    ) AS percentage,
    ROUND(AVG(delivery_duration_days), 2)
        AS avg_delivery_days,
    ROUND(AVG(delivery_delay_days), 2)
        AS avg_delay_days
FROM ecommerce_analytics_model.fact_orders
GROUP BY delivery_status
ORDER BY total_orders DESC;

-- Payments Fact Pre-Population Validation

SELECT
    (SELECT COUNT(*)
     FROM ecommerce_analytics.order_payments)
        AS source_records,
    (SELECT COUNT(*)
     FROM ecommerce_analytics_model.fact_payments)
        AS destination_records;
        
        -- Populate Payments Fact Table

INSERT INTO ecommerce_analytics_model.fact_payments (
    order_id,
    payment_sequential,
    customer_id,
    purchase_date,
    order_status,
    payment_type,
    payment_installments,
    payment_value
)
SELECT
    p.order_id,
    p.payment_sequential,
    o.customer_id,
    DATE(o.order_purchase_timestamp),
    o.order_status,
    p.payment_type,
    p.payment_installments,
    p.payment_value
FROM ecommerce_analytics.order_payments p
INNER JOIN ecommerce_analytics.orders o
    ON p.order_id = o.order_id;
    
    -- Payments Fact Record Validation

SELECT
    COUNT(*) AS total_records,
    COUNT(DISTINCT order_id)
        AS unique_orders,
    COUNT(DISTINCT order_id, payment_sequential)
        AS unique_payment_keys,
    COUNT(*) -
    COUNT(DISTINCT order_id, payment_sequential)
        AS duplicate_payment_keys,
    SUM(payment_value)
        AS total_payment_value,
    ROUND(AVG(payment_installments), 2)
        AS average_installments
FROM ecommerce_analytics_model.fact_payments;

-- Payment Financial Integrity Validation
WITH payment_totals AS (
    SELECT
        (SELECT SUM(payment_value)
         FROM ecommerce_analytics.order_payments)
            AS source_payment_value,
        (SELECT SUM(payment_value)
         FROM ecommerce_analytics_model.fact_payments)
            AS target_payment_value
)
SELECT
    source_payment_value,
    target_payment_value,
    target_payment_value - source_payment_value
        AS difference,
    CASE
        WHEN source_payment_value = target_payment_value
        THEN 'Passed'
        ELSE 'Failed'
    END AS validation_status
FROM payment_totals;

-- Payment Method Distribution
SELECT
    payment_type,
    COUNT(*) AS payment_records,
    COUNT(DISTINCT order_id)
        AS unique_orders,
    SUM(payment_value)
        AS total_payment_value,
    ROUND(AVG(payment_installments), 2)
        AS average_installments
FROM ecommerce_analytics_model.fact_payments
GROUP BY payment_type
ORDER BY total_payment_value DESC;

-- Reviews Fact Pre-Population Validation

SELECT
    (SELECT COUNT(*)
     FROM ecommerce_analytics.order_reviews)
        AS source_records,
    (SELECT COUNT(*)
     FROM ecommerce_analytics_model.fact_reviews)
        AS destination_records;
        
        -- Populate Reviews Fact Table

INSERT INTO ecommerce_analytics_model.fact_reviews (
    review_row_id,
    review_id,
    order_id,
    customer_id,
    purchase_date,
    order_status,
    review_score,
    review_comment_title,
    review_comment_message,
    review_creation_date,
    review_answer_timestamp,
    review_sentiment
)
SELECT
    r.review_row_id,
    r.review_id,
    r.order_id,
    o.customer_id,
    DATE(o.order_purchase_timestamp),
    o.order_status,
    r.review_score,
    r.review_comment_title,
    r.review_comment_message,
    r.review_creation_date,
    r.review_answer_timestamp,
    CASE
        WHEN r.review_score IN (4, 5)
            THEN 'Positive'
        WHEN r.review_score = 3
            THEN 'Neutral'
        WHEN r.review_score IN (1, 2)
            THEN 'Negative'
        ELSE 'Invalid'
    END AS review_sentiment
FROM ecommerce_analytics.order_reviews r
INNER JOIN ecommerce_analytics.orders o
    ON r.order_id = o.order_id;
    
    -- Reviews Fact Record Validation
SELECT
    COUNT(*) AS total_records,
    COUNT(DISTINCT review_row_id)
        AS unique_review_keys,
    COUNT(*) - COUNT(DISTINCT review_row_id)
        AS duplicate_review_keys,
    COUNT(DISTINCT review_id)
        AS distinct_review_ids,
    COUNT(DISTINCT order_id)
        AS reviewed_orders,
    ROUND(AVG(
        CASE
            WHEN review_score BETWEEN 1 AND 5
            THEN review_score
        END
    ), 2) AS average_review_score,
    SUM(CASE
        WHEN review_score NOT BETWEEN 1 AND 5
        THEN 1 ELSE 0
    END) AS invalid_review_scores
FROM ecommerce_analytics_model.fact_reviews;

-- Review Sentiment Distribution
SELECT
    review_sentiment,
    COUNT(*) AS total_reviews,
    ROUND(
        COUNT(*) * 100.0 /
        (SELECT COUNT(*)
         FROM ecommerce_analytics_model.fact_reviews),
        2
    ) AS percentage,
    ROUND(AVG(review_score), 2)
        AS average_review_score
FROM ecommerce_analytics_model.fact_reviews
GROUP BY review_sentiment
ORDER BY total_reviews DESC;

-- Review Comment Integrity Validation
SELECT
    'Source' AS dataset,
    SUM(review_comment_title IS NULL)
        AS missing_titles,
    SUM(review_comment_message IS NULL)
        AS missing_messages
FROM ecommerce_analytics.order_reviews
UNION ALL
SELECT
    'Analytical',
    SUM(review_comment_title IS NULL),
    SUM(review_comment_message IS NULL)
FROM ecommerce_analytics_model.fact_reviews;

-- Consolidated Fact Table Population Validation
WITH fact_counts AS (
    SELECT
        'fact_sales' AS fact_table,
        (SELECT COUNT(*)
         FROM ecommerce_analytics.order_items)
            AS source_records,
        (SELECT COUNT(*)
         FROM ecommerce_analytics_model.fact_sales)
            AS target_records
    UNION ALL
    SELECT
        'fact_orders',
        (SELECT COUNT(*)
         FROM ecommerce_analytics.orders),
        (SELECT COUNT(*)
         FROM ecommerce_analytics_model.fact_orders)
    UNION ALL
    SELECT
        'fact_payments',
        (SELECT COUNT(*)
         FROM ecommerce_analytics.order_payments),
        (SELECT COUNT(*)
         FROM ecommerce_analytics_model.fact_payments)
    UNION ALL
    SELECT
        'fact_reviews',
        (SELECT COUNT(*)
         FROM ecommerce_analytics.order_reviews),
        (SELECT COUNT(*)
         FROM ecommerce_analytics_model.fact_reviews)
)
SELECT
    fact_table,
    source_records,
    target_records,
    target_records - source_records
        AS record_difference,
    CASE
        WHEN source_records = target_records
        THEN 'Passed'
        ELSE 'Failed'
    END AS validation_status
FROM fact_counts;

-- Total Fact Records Validation

WITH fact_totals AS (
    SELECT COUNT(*) AS records
    FROM ecommerce_analytics_model.fact_sales
    UNION ALL
    SELECT COUNT(*)
    FROM ecommerce_analytics_model.fact_orders
    UNION ALL
    SELECT COUNT(*)
    FROM ecommerce_analytics_model.fact_payments
    UNION ALL
    SELECT COUNT(*)
    FROM ecommerce_analytics_model.fact_reviews
)
SELECT
    415201 AS expected_records,
    SUM(records) AS actual_records,
    SUM(records) - 415201 AS difference,
    CASE
        WHEN SUM(records) = 415201
        THEN 'Passed'
        ELSE 'Failed'
    END AS validation_status
FROM fact_totals;

-- Analytical Database Inventory
SELECT
    'dim_customer' AS table_name,
    'Dimension' AS table_type,
    COUNT(*) AS total_records
FROM ecommerce_analytics_model.dim_customer
UNION ALL
SELECT 'dim_product', 'Dimension', COUNT(*)
FROM ecommerce_analytics_model.dim_product
UNION ALL
SELECT 'dim_seller', 'Dimension', COUNT(*)
FROM ecommerce_analytics_model.dim_seller
UNION ALL
SELECT 'dim_date', 'Dimension', COUNT(*)
FROM ecommerce_analytics_model.dim_date
UNION ALL
SELECT 'fact_sales', 'Fact', COUNT(*)
FROM ecommerce_analytics_model.fact_sales
UNION ALL
SELECT 'fact_orders', 'Fact', COUNT(*)
FROM ecommerce_analytics_model.fact_orders
UNION ALL
SELECT 'fact_payments', 'Fact', COUNT(*)
FROM ecommerce_analytics_model.fact_payments
UNION ALL
SELECT 'fact_reviews', 'Fact', COUNT(*)
FROM ecommerce_analytics_model.fact_reviews;

