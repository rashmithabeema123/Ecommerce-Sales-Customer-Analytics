USE ecommerce_analytics_model;

SELECT
    SUM(total_records) AS actual_records,
    551784 AS expected_records,

    CASE
        WHEN SUM(total_records) = 551784
        THEN 'Passed'
        ELSE 'Failed'
    END AS validation_status

FROM (

    SELECT COUNT(*) AS total_records FROM dim_customer
    UNION ALL
    SELECT COUNT(*) FROM dim_product
    UNION ALL
    SELECT COUNT(*) FROM dim_seller
    UNION ALL
    SELECT COUNT(*) FROM dim_date
    UNION ALL
    SELECT COUNT(*) FROM fact_sales
    UNION ALL
    SELECT COUNT(*) FROM fact_orders
    UNION ALL
    SELECT COUNT(*) FROM fact_payments
    UNION ALL
    SELECT COUNT(*) FROM fact_reviews

) AS model_records;

-- Source-to-Analytical Financial Validation

WITH financial_validation AS (

    SELECT
        'Product Value' AS metric,
        (SELECT SUM(price)
         FROM ecommerce_analytics.order_items)
            AS source_value,
        (SELECT SUM(price)
         FROM fact_sales)
            AS target_value

    UNION ALL

    SELECT
        'Freight Value',
        (SELECT SUM(freight_value)
         FROM ecommerce_analytics.order_items),
        (SELECT SUM(freight_value)
         FROM fact_sales)

    UNION ALL

    SELECT
        'Payment Value',
        (SELECT SUM(payment_value)
         FROM ecommerce_analytics.order_payments),
        (SELECT SUM(payment_value)
         FROM fact_payments)

)

SELECT
    metric,
    source_value,
    target_value,
    target_value - source_value AS difference,

    CASE
        WHEN source_value = target_value
        THEN 'Passed'
        ELSE 'Failed'
    END AS validation_status

FROM financial_validation;

-- Analytical Business Rule Validation

SELECT
    'Item Value Calculation' AS validation_check,
    COUNT(*) AS failed_records
FROM fact_sales
WHERE total_item_value <> price + freight_value

UNION ALL

SELECT 'Item Quantity', COUNT(*)
FROM fact_sales
WHERE item_quantity <> 1

UNION ALL

SELECT 'Order Count', COUNT(*)
FROM fact_orders
WHERE order_count <> 1

UNION ALL

SELECT 'Negative Delivery Duration', COUNT(*)
FROM fact_orders
WHERE delivery_duration_days < 0

UNION ALL

SELECT 'On Time Delivery', COUNT(*)
FROM fact_orders
WHERE delivery_status = 'On Time'
AND (delivery_delay_days > 0
     OR delivery_delay_days IS NULL)

UNION ALL

SELECT 'Late Delivery', COUNT(*)
FROM fact_orders
WHERE delivery_status = 'Late'
AND (delivery_delay_days <= 0
     OR delivery_delay_days IS NULL)

UNION ALL

SELECT 'Ineligible Delivery Metrics', COUNT(*)
FROM fact_orders
WHERE delivery_status IN ('Unknown', 'Not Delivered')
AND (delivery_duration_days IS NOT NULL
     OR delivery_delay_days IS NOT NULL)

UNION ALL

SELECT 'Review Sentiment Classification', COUNT(*)
FROM fact_reviews
WHERE review_sentiment <>

    CASE
        WHEN review_score IN (4,5) THEN 'Positive'
        WHEN review_score = 3 THEN 'Neutral'
        WHEN review_score IN (1,2) THEN 'Negative'
        ELSE 'Invalid'
    END;
    