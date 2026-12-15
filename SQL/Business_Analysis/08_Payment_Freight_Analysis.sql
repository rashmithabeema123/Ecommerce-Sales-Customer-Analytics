USE ecommerce_analytics_model;

-- Payment method analysis

SELECT
    payment_type,
    COUNT(*) AS total_transactions,
    COUNT(DISTINCT order_id) AS total_orders,
    ROUND(SUM(payment_value), 2) AS total_payment_value,
    ROUND(AVG(payment_value), 2) AS average_payment_value,
    ROUND(AVG(payment_installments), 2) AS average_installments

FROM fact_payments

WHERE order_status = 'delivered'

GROUP BY payment_type

ORDER BY total_payment_value DESC;

-- Payment method percentage analysis

WITH payment_summary AS (
    SELECT
        payment_type,
        COUNT(*) AS total_transactions,
        SUM(payment_value) AS total_payment_value

    FROM fact_payments

    WHERE order_status = 'delivered'

    GROUP BY payment_type
)

SELECT
    payment_type,
    total_transactions,
    ROUND(total_payment_value, 2) AS total_payment_value,

    ROUND(
        total_transactions * 100.0 /
        NULLIF(SUM(total_transactions) OVER (), 0),
        2
    ) AS transaction_percentage,

    ROUND(
        total_payment_value * 100.0 /
        NULLIF(SUM(total_payment_value) OVER (), 0),
        2
    ) AS payment_value_percentage

FROM payment_summary

ORDER BY total_payment_value DESC;

-- Credit card installment preferences

SELECT
    payment_installments,
    COUNT(*) AS total_transactions,
    COUNT(DISTINCT order_id) AS total_orders,
    ROUND(SUM(payment_value), 2) AS total_payment_value,
    ROUND(AVG(payment_value), 2) AS average_payment_value

FROM fact_payments

WHERE order_status = 'delivered'
    AND payment_type = 'credit_card'

GROUP BY payment_installments

ORDER BY payment_installments;

-- Orders using multiple payment methods

WITH order_payment_summary AS (
    SELECT
        order_id,
        COUNT(*) AS payment_records,
        COUNT(DISTINCT payment_type) AS payment_methods,
        SUM(payment_value) AS total_payment_value

    FROM fact_payments

    WHERE order_status = 'delivered'

    GROUP BY order_id
)

SELECT
    CASE
        WHEN payment_methods > 1
            THEN 'Multiple Payment Methods'
        ELSE 'Single Payment Method'
    END AS payment_category,

    COUNT(*) AS total_orders,
    SUM(payment_records) AS total_payment_records,
    ROUND(SUM(total_payment_value), 2) AS total_payment_value

FROM order_payment_summary

GROUP BY payment_category;

-- Overall freight performance

SELECT
    ROUND(SUM(price), 2) AS total_gmv,

    ROUND(SUM(freight_value), 2) AS total_freight,

    ROUND(SUM(total_item_value), 2) AS total_item_value,

    ROUND(AVG(freight_value), 2) AS average_freight_per_item,

    ROUND(
        SUM(freight_value) /
        NULLIF(COUNT(DISTINCT order_id), 0),
        2
    ) AS average_freight_per_order,

    ROUND(
        SUM(freight_value) * 100.0 /
        NULLIF(SUM(price), 0),
        2
    ) AS freight_to_product_ratio

FROM fact_sales

WHERE order_status = 'delivered';

-- Freight analysis by product category

SELECT
    p.product_category_name_english AS category,
    SUM(s.item_quantity) AS items_sold,
    ROUND(SUM(s.price), 2) AS total_gmv,
    ROUND(SUM(s.freight_value), 2) AS total_freight,
    ROUND(AVG(s.freight_value), 2) AS average_freight,

    ROUND(
        SUM(s.freight_value) * 100.0 /
        NULLIF(SUM(s.price), 0),
        2
    ) AS freight_to_product_ratio

FROM fact_sales s

INNER JOIN dim_product p
    ON s.product_id = p.product_id

WHERE s.order_status = 'delivered'

GROUP BY p.product_category_name_english

ORDER BY freight_to_product_ratio DESC;

-- Order-level financial reconciliation

WITH order_sales AS (
    SELECT
        order_id,
        SUM(price) AS product_value,
        SUM(freight_value) AS freight_value,
        SUM(total_item_value) AS total_item_value

    FROM fact_sales

    WHERE order_status = 'delivered'

    GROUP BY order_id
),

order_payments AS (
    SELECT
        order_id,
        SUM(payment_value) AS total_payment_value

    FROM fact_payments

    WHERE order_status = 'delivered'

    GROUP BY order_id
),

reconciliation AS (
    SELECT
        o.order_id,
        COALESCE(s.total_item_value, 0) AS item_value,
        COALESCE(p.total_payment_value, 0) AS payment_value,

        CASE
            WHEN s.order_id IS NULL
                THEN 'Missing Sales Records'
            WHEN p.order_id IS NULL
                THEN 'Missing Payment Records'
            WHEN ABS(
                p.total_payment_value - s.total_item_value
            ) <= 0.01
                THEN 'Matched'
            ELSE 'Difference Identified'
        END AS reconciliation_status

    FROM fact_orders o

    LEFT JOIN order_sales s
        ON o.order_id = s.order_id

    LEFT JOIN order_payments p
        ON o.order_id = p.order_id

    WHERE o.order_status = 'delivered'
)

SELECT
    reconciliation_status,
    COUNT(*) AS total_orders,
    ROUND(SUM(item_value), 2) AS total_item_value,
    ROUND(SUM(payment_value), 2) AS total_payment_value,

    ROUND(
        SUM(payment_value - item_value), 2
    ) AS net_difference

FROM reconciliation

GROUP BY reconciliation_status;

-- Source-to-model financial validation

WITH validation AS (

    SELECT
        'Delivered Payment Value' AS validation_name,

        (
            SELECT SUM(p.payment_value)
            FROM ecommerce_analytics.order_payments p
            INNER JOIN ecommerce_analytics.orders o
                ON p.order_id = o.order_id
            WHERE o.order_status = 'delivered'
        ) AS source_value,

        (
            SELECT SUM(payment_value)
            FROM fact_payments
            WHERE order_status = 'delivered'
        ) AS model_value

    UNION ALL

    SELECT
        'Delivered Freight Value',

        (
            SELECT SUM(i.freight_value)
            FROM ecommerce_analytics.order_items i
            INNER JOIN ecommerce_analytics.orders o
                ON i.order_id = o.order_id
            WHERE o.order_status = 'delivered'
        ),

        (
            SELECT SUM(freight_value)
            FROM fact_sales
            WHERE order_status = 'delivered'
        )
)

SELECT
    validation_name,
    ROUND(source_value, 2) AS source_value,
    ROUND(model_value, 2) AS model_value,
    ROUND(model_value - source_value, 2) AS difference,

    CASE
        WHEN source_value = model_value
            THEN 'Passed'
        ELSE 'Failed'
    END AS validation_status

FROM validation;