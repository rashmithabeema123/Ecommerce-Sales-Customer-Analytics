USE ecommerce_analytics_model;

-- Customer purchase frequency

WITH customer_orders AS (
    SELECT
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS total_orders

    FROM fact_orders o

    INNER JOIN dim_customer c
        ON o.customer_id = c.customer_id

    WHERE o.order_status = 'delivered'

    GROUP BY c.customer_unique_id
)

SELECT
    total_orders AS purchase_frequency,
    COUNT(*) AS total_customers

FROM customer_orders

GROUP BY total_orders

ORDER BY purchase_frequency;

-- Customer-level spending analysis

WITH order_sales AS (
    SELECT
        order_id,
        SUM(price) AS order_gmv

    FROM fact_sales

    WHERE order_status = 'delivered'

    GROUP BY order_id
)

SELECT
    c.customer_unique_id,

    COUNT(DISTINCT o.order_id) AS total_orders,

    ROUND(
        SUM(COALESCE(s.order_gmv, 0)), 2
    ) AS total_spending,

    ROUND(
        SUM(COALESCE(s.order_gmv, 0)) /
        NULLIF(COUNT(DISTINCT o.order_id), 0),
        2
    ) AS average_order_value,

    MIN(o.purchase_date) AS first_purchase,

    MAX(o.purchase_date) AS last_purchase

FROM fact_orders o

INNER JOIN dim_customer c
    ON o.customer_id = c.customer_id

LEFT JOIN order_sales s
    ON o.order_id = s.order_id

WHERE o.order_status = 'delivered'

GROUP BY c.customer_unique_id

ORDER BY total_spending DESC, c.customer_unique_id;

-- Compare one-time and repeat customers

WITH order_sales AS (
    SELECT
        order_id,
        SUM(price) AS order_gmv
    FROM fact_sales
    WHERE order_status = 'delivered'
    GROUP BY order_id
),

customer_summary AS (
    SELECT
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS total_orders,
        SUM(COALESCE(s.order_gmv, 0)) AS total_spending

    FROM fact_orders o

    INNER JOIN dim_customer c
        ON o.customer_id = c.customer_id

    LEFT JOIN order_sales s
        ON o.order_id = s.order_id

    WHERE o.order_status = 'delivered'

    GROUP BY c.customer_unique_id
),

customer_classification AS (
    SELECT
        *,
        CASE
            WHEN total_orders > 1
                THEN 'Repeat Customer'
            ELSE 'One-Time Customer'
        END AS customer_type

    FROM customer_summary
)

SELECT
    customer_type,
    COUNT(*) AS total_customers,
    SUM(total_orders) AS total_orders,
    ROUND(SUM(total_spending), 2) AS total_gmv,
    ROUND(AVG(total_spending), 2) AS average_spending,
    ROUND(AVG(total_orders), 2) AS average_orders

FROM customer_classification

GROUP BY customer_type;

-- Top 10 customers by total spending

WITH customer_sales AS (
    SELECT
        c.customer_unique_id,
        SUM(s.price) AS total_spending,
        COUNT(DISTINCT s.order_id) AS orders_with_items

    FROM fact_sales s

    INNER JOIN dim_customer c
        ON s.customer_id = c.customer_id

    WHERE s.order_status = 'delivered'

    GROUP BY c.customer_unique_id
)

SELECT
    customer_unique_id,
    ROUND(total_spending, 2) AS total_spending,
    orders_with_items,

    DENSE_RANK() OVER (
        ORDER BY total_spending DESC
    ) AS customer_rank

FROM customer_sales

ORDER BY customer_rank, customer_unique_id

LIMIT 10;

-- Customer spending segmentation

WITH customer_sales AS (
    SELECT
        c.customer_unique_id,
        SUM(s.price) AS total_spending

    FROM fact_sales s

    INNER JOIN dim_customer c
        ON s.customer_id = c.customer_id

    WHERE s.order_status = 'delivered'

    GROUP BY c.customer_unique_id
),

customer_segments AS (
    SELECT
        *,
        CASE
            WHEN total_spending >= 500
                THEN 'High Value'
            WHEN total_spending >= 100
                THEN 'Medium Value'
            ELSE 'Low Value'
        END AS customer_segment

    FROM customer_sales
)

SELECT
    customer_segment,
    COUNT(*) AS total_customers,
    ROUND(SUM(total_spending), 2) AS total_gmv,
    ROUND(AVG(total_spending), 2) AS average_spending,

    ROUND(
        SUM(total_spending) * 100.0 /
        NULLIF(SUM(SUM(total_spending)) OVER (), 0),
        2
    ) AS sales_contribution_percentage

FROM customer_segments

GROUP BY customer_segment

ORDER BY total_gmv DESC;

-- Analyse days between repeat purchases

WITH customer_purchases AS (
    SELECT
        c.customer_unique_id,
        o.order_id,
        o.order_purchase_timestamp,

        LAG(o.order_purchase_timestamp) OVER (
            PARTITION BY c.customer_unique_id
            ORDER BY o.order_purchase_timestamp, o.order_id
        ) AS previous_purchase

    FROM fact_orders o

    INNER JOIN dim_customer c
        ON o.customer_id = c.customer_id

    WHERE o.order_status = 'delivered'
),

purchase_intervals AS (
    SELECT
        customer_unique_id,

        TIMESTAMPDIFF(
            SECOND,
            previous_purchase,
            order_purchase_timestamp
        ) / 86400.0 AS days_between_purchases

    FROM customer_purchases

    WHERE previous_purchase IS NOT NULL
)

SELECT
    COUNT(DISTINCT customer_unique_id) AS repeat_customers,

    COUNT(*) AS repeat_purchase_intervals,

    ROUND(
        AVG(days_between_purchases), 2
    ) AS average_days_between_purchases,

    ROUND(
        MAX(days_between_purchases), 2
    ) AS maximum_days_between_purchases

FROM purchase_intervals;

-- Validate customer spending totals

WITH customer_sales AS (
    SELECT
        c.customer_unique_id,
        SUM(s.price) AS total_spending

    FROM fact_sales s

    INNER JOIN dim_customer c
        ON s.customer_id = c.customer_id

    WHERE s.order_status = 'delivered'

    GROUP BY c.customer_unique_id
),

customer_total AS (
    SELECT SUM(total_spending) AS customer_gmv
    FROM customer_sales
),

overall_total AS (
    SELECT SUM(price) AS overall_gmv
    FROM fact_sales
    WHERE order_status = 'delivered'
)

SELECT
    customer_gmv,
    overall_gmv,

    ROUND(
        customer_gmv - overall_gmv, 2
    ) AS difference,

    CASE
        WHEN customer_gmv = overall_gmv
            THEN 'Passed'
        ELSE 'Failed'
    END AS validation_status

FROM customer_total
CROSS JOIN overall_total;