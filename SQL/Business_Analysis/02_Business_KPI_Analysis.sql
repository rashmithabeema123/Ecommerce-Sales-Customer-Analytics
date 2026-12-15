USE ecommerce_analytics_model;

-- KPI01: Gross Merchandise Value
SELECT
    ROUND(SUM(price), 2) AS GMV
FROM fact_sales
WHERE order_status = 'delivered';
-- KPI02: Total Orders
SELECT
    COUNT(DISTINCT order_id) AS total_orders
FROM fact_orders;
-- KPI03: Total Customers
SELECT
    COUNT(DISTINCT customer_unique_id) AS total_customers
FROM dim_customer;

-- KPI04: Average Order Value

WITH sales_summary AS (
    SELECT SUM(price) AS total_gmv
    FROM fact_sales
    WHERE order_status = 'delivered'
),

order_summary AS (
    SELECT COUNT(DISTINCT order_id) AS delivered_orders
    FROM fact_orders
    WHERE order_status = 'delivered'
)

SELECT
    total_gmv,
    delivered_orders,
    ROUND(
        total_gmv / NULLIF(delivered_orders, 0),
        2
    ) AS average_order_value
FROM sales_summary
CROSS JOIN order_summary;

-- KPI05: Monthly Sales Growth

WITH monthly_sales AS (
    SELECT
        DATE_FORMAT(purchase_date, '%Y-%m') AS sales_month,
        SUM(price) AS monthly_gmv
    FROM fact_sales
    WHERE order_status = 'delivered'
    GROUP BY DATE_FORMAT(purchase_date, '%Y-%m')
),

monthly_comparison AS (
    SELECT
        sales_month,
        monthly_gmv,

        LAG(monthly_gmv) OVER (
            ORDER BY sales_month
        ) AS previous_month_gmv,

        LAG(sales_month) OVER (
            ORDER BY sales_month
        ) AS previous_month,

        MIN(sales_month) OVER () AS first_month,
        MAX(sales_month) OVER () AS last_month

    FROM monthly_sales
)

SELECT
    sales_month,
    ROUND(monthly_gmv, 2) AS monthly_gmv,
    ROUND(previous_month_gmv, 2) AS previous_month_gmv,

    CASE
        WHEN sales_month IN (first_month, last_month)
            THEN NULL

        WHEN previous_month = first_month
            THEN NULL

        WHEN previous_month_gmv IS NULL
             OR previous_month_gmv <= 0
            THEN NULL

        WHEN PERIOD_DIFF(
            REPLACE(sales_month, '-', ''),
            REPLACE(previous_month, '-', '')
        ) <> 1
            THEN NULL

        ELSE ROUND(
            (monthly_gmv - previous_month_gmv)
            / previous_month_gmv * 100,
            2
        )
    END AS monthly_growth_percentage

FROM monthly_comparison
ORDER BY sales_month;

-- KPI06: Repeat Purchase Rate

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
    COUNT(*) AS total_delivered_customers,

    SUM(
        CASE WHEN total_orders = 1
        THEN 1 ELSE 0 END
    ) AS one_time_customers,

    SUM(
        CASE WHEN total_orders > 1
        THEN 1 ELSE 0 END
    ) AS repeat_customers,

    ROUND(
        SUM(
            CASE WHEN total_orders > 1
            THEN 1 ELSE 0 END
        ) * 100.0 / NULLIF(COUNT(*), 0),
        2
    ) AS repeat_purchase_rate

FROM customer_orders;

-- KPI07: Cancellation Rate

SELECT
    COUNT(DISTINCT order_id) AS total_orders,

    COUNT(DISTINCT CASE
        WHEN order_status = 'canceled'
        THEN order_id
    END) AS cancelled_orders,

    ROUND(
        COUNT(DISTINCT CASE
            WHEN order_status = 'canceled'
            THEN order_id
        END) * 100.0
        / NULLIF(COUNT(DISTINCT order_id), 0),
        2
    ) AS cancellation_rate

FROM fact_orders;

-- KPI08 and KPI09: Delivery Performance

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
        SUM(
            CASE WHEN delivery_status = 'On Time'
            THEN 1 ELSE 0 END
        ) * 100.0 / NULLIF(COUNT(*), 0),
        2
    ) AS on_time_delivery_rate,

    ROUND(
        AVG(delivery_duration_days),
        2
    ) AS average_delivery_days

FROM fact_orders

WHERE order_status = 'delivered'
    AND delivery_status IN ('On Time', 'Late')
    AND delivery_duration_days IS NOT NULL
    AND delivery_delay_days IS NOT NULL;
    
    -- KPI10: Average Review Score

SELECT
    COUNT(*) AS total_valid_reviews,

    ROUND(
        AVG(review_score),
        2
    ) AS average_review_score

FROM fact_reviews

WHERE review_score BETWEEN 1 AND 5;