USE ecommerce_analytics_model;

-- Order status analysis

SELECT
    order_status,
    COUNT(*) AS total_orders,

    ROUND(
        COUNT(*) * 100.0 /
        NULLIF(SUM(COUNT(*)) OVER (), 0),
        2
    ) AS order_percentage

FROM fact_orders

GROUP BY order_status

ORDER BY total_orders DESC;

-- Monthly cancellation analysis

SELECT
    DATE_FORMAT(purchase_date, '%Y-%m') AS order_month,

    COUNT(*) AS total_orders,

    SUM(
        CASE WHEN order_status = 'canceled'
        THEN 1 ELSE 0 END
    ) AS cancelled_orders,

    ROUND(
        SUM(
            CASE WHEN order_status = 'canceled'
            THEN 1 ELSE 0 END
        ) * 100.0 / NULLIF(COUNT(*), 0),
        2
    ) AS cancellation_rate

FROM fact_orders

GROUP BY DATE_FORMAT(purchase_date, '%Y-%m')

ORDER BY order_month;

-- Delivery performance overview

SELECT
    COUNT(*) AS valid_deliveries,

    SUM(
        CASE WHEN delivery_status = 'On Time'
        THEN 1 ELSE 0 END
    ) AS on_time_deliveries,

    SUM(
        CASE WHEN delivery_status = 'Late'
        THEN 1 ELSE 0 END
    ) AS late_deliveries,

    ROUND(
        AVG(delivery_duration_days), 2
    ) AS average_delivery_days,

    ROUND(
        SUM(
            CASE WHEN delivery_status = 'On Time'
            THEN 1 ELSE 0 END
        ) * 100.0 / NULLIF(COUNT(*), 0),
        2
    ) AS on_time_delivery_rate,

    ROUND(
        SUM(
            CASE WHEN delivery_status = 'Late'
            THEN 1 ELSE 0 END
        ) * 100.0 / NULLIF(COUNT(*), 0),
        2
    ) AS late_delivery_rate

FROM fact_orders

WHERE order_status = 'delivered'
    AND delivery_status IN ('On Time', 'Late')
    AND delivery_duration_days IS NOT NULL
    AND delivery_delay_days IS NOT NULL;
    
    -- Regional delivery performance

SELECT
    c.customer_state,
    COUNT(*) AS valid_deliveries,

    ROUND(
        AVG(o.delivery_duration_days), 2
    ) AS average_delivery_days,

    SUM(
        CASE WHEN o.delivery_status = 'Late'
        THEN 1 ELSE 0 END
    ) AS late_deliveries,

    ROUND(
        SUM(
            CASE WHEN o.delivery_status = 'Late'
            THEN 1 ELSE 0 END
        ) * 100.0 / NULLIF(COUNT(*), 0),
        2
    ) AS late_delivery_rate

FROM fact_orders o

INNER JOIN dim_customer c
    ON o.customer_id = c.customer_id

WHERE o.order_status = 'delivered'
    AND o.delivery_status IN ('On Time', 'Late')
    AND o.delivery_duration_days IS NOT NULL
    AND o.delivery_delay_days IS NOT NULL

GROUP BY c.customer_state

HAVING COUNT(*) >= 100

ORDER BY late_delivery_rate DESC;

-- Delivery delay severity

WITH delay_classification AS (
    SELECT
        order_id,
        delivery_delay_days,

        CASE
            WHEN delivery_delay_days <= 3
                THEN 'Minor Delay'
            WHEN delivery_delay_days <= 7
                THEN 'Moderate Delay'
            WHEN delivery_delay_days <= 15
                THEN 'Major Delay'
            ELSE 'Severe Delay'
        END AS delay_category

    FROM fact_orders

    WHERE order_status = 'delivered'
        AND delivery_status = 'Late'
        AND delivery_delay_days > 0
        AND delivery_duration_days IS NOT NULL
)

SELECT
    delay_category,
    COUNT(*) AS total_late_orders,

    ROUND(
        AVG(delivery_delay_days), 2
    ) AS average_delay_days,

    ROUND(
        COUNT(*) * 100.0 /
        NULLIF(SUM(COUNT(*)) OVER (), 0),
        2
    ) AS percentage_of_late_orders

FROM delay_classification

GROUP BY delay_category

ORDER BY average_delay_days;

-- Seller-associated delivery performance

WITH seller_orders AS (
    SELECT DISTINCT
        seller_id,
        order_id

    FROM fact_sales

    WHERE order_status = 'delivered'
)

SELECT
    s.seller_id,
    COUNT(*) AS valid_deliveries,

    ROUND(
        AVG(o.delivery_duration_days), 2
    ) AS average_delivery_days,

    SUM(
        CASE WHEN o.delivery_status = 'Late'
        THEN 1 ELSE 0 END
    ) AS late_deliveries,

    ROUND(
        SUM(
            CASE WHEN o.delivery_status = 'Late'
            THEN 1 ELSE 0 END
        ) * 100.0 / NULLIF(COUNT(*), 0),
        2
    ) AS late_delivery_rate

FROM seller_orders s

INNER JOIN fact_orders o
    ON s.order_id = o.order_id

WHERE o.order_status = 'delivered'
    AND o.delivery_status IN ('On Time', 'Late')
    AND o.delivery_duration_days IS NOT NULL
    AND o.delivery_delay_days IS NOT NULL

GROUP BY s.seller_id

HAVING COUNT(*) >= 50

ORDER BY late_delivery_rate DESC, s.seller_id

LIMIT 20;

-- Cancelled order merchandise value

SELECT
    COUNT(DISTINCT order_id) AS cancelled_orders_with_items,

    SUM(item_quantity) AS cancelled_items,

    ROUND(
        COALESCE(SUM(price), 0), 2
    ) AS cancelled_merchandise_value,

    ROUND(
        COALESCE(SUM(freight_value), 0), 2
    ) AS associated_freight_value

FROM fact_sales

WHERE order_status = 'canceled';

-- Delivery and cancellation validation

WITH order_summary AS (
    SELECT
        COUNT(*) AS total_orders,

        SUM(
            CASE WHEN order_status = 'delivered'
            THEN 1 ELSE 0 END
        ) AS delivered_orders,

        SUM(
            CASE WHEN order_status = 'canceled'
            THEN 1 ELSE 0 END
        ) AS cancelled_orders,

        SUM(
            CASE WHEN order_status NOT IN
                ('delivered', 'canceled')
            THEN 1 ELSE 0 END
        ) AS other_orders

    FROM fact_orders
),

delivery_summary AS (
    SELECT
        COUNT(*) AS delivered_orders,

        SUM(
            CASE WHEN delivery_status = 'On Time'
            THEN 1 ELSE 0 END
        ) AS on_time_deliveries,

        SUM(
            CASE WHEN delivery_status = 'Late'
            THEN 1 ELSE 0 END
        ) AS late_deliveries,

        SUM(
            CASE WHEN delivery_status = 'Unknown'
            THEN 1 ELSE 0 END
        ) AS unknown_deliveries

    FROM fact_orders

    WHERE order_status = 'delivered'
)

SELECT
    'Order Status Validation' AS validation_name,
    total_orders AS expected_value,

    delivered_orders + cancelled_orders +
    other_orders AS actual_value,

    CASE
        WHEN total_orders =
            delivered_orders + cancelled_orders + other_orders
        THEN 'Passed'
        ELSE 'Failed'
    END AS validation_status

FROM order_summary

UNION ALL

SELECT
    'Delivery Classification Validation',
    delivered_orders,

    on_time_deliveries + late_deliveries +
    unknown_deliveries,

    CASE
        WHEN delivered_orders =
            on_time_deliveries + late_deliveries +
            unknown_deliveries
        THEN 'Passed'
        ELSE 'Failed'
    END

FROM delivery_summary;