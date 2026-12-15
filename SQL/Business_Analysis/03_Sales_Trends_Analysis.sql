USE ecommerce_analytics_model;

-- Monthly sales performance

   WITH monthly_sales AS (
 SELECT
        DATE_FORMAT(purchase_date, '%Y-%m') AS sales_month,
        SUM(price) AS total_gmv,
        SUM(item_quantity) AS items_sold,
        SUM(freight_value) AS total_freight
    FROM fact_sales
    WHERE order_status = 'delivered'
    GROUP BY DATE_FORMAT(purchase_date, '%Y-%m')
),

monthly_orders AS (
    SELECT
        DATE_FORMAT(purchase_date, '%Y-%m') AS sales_month,
        COUNT(DISTINCT order_id) AS total_orders
    FROM fact_orders
    WHERE order_status = 'delivered'
    GROUP BY DATE_FORMAT(purchase_date, '%Y-%m')
)

SELECT
    o.sales_month,
    ROUND(COALESCE(s.total_gmv, 0), 2) AS total_gmv,
    o.total_orders,
    COALESCE(s.items_sold, 0) AS items_sold,
    ROUND(COALESCE(s.total_freight, 0), 2) AS total_freight,
    ROUND(
        COALESCE(s.total_gmv, 0) /
        NULLIF(o.total_orders, 0), 2
    ) AS average_order_value

FROM monthly_orders o
LEFT JOIN monthly_sales s
    ON o.sales_month = s.sales_month

ORDER BY o.sales_month;
-- Quarterly sales performance

SELECT
    YEAR(purchase_date) AS sales_year,
    QUARTER(purchase_date) AS sales_quarter,
    ROUND(SUM(price), 2) AS total_gmv,
    COUNT(DISTINCT order_id) AS orders_with_items,
    SUM(item_quantity) AS items_sold,
    ROUND(SUM(freight_value), 2) AS total_freight

FROM fact_sales

WHERE order_status = 'delivered'

GROUP BY
    YEAR(purchase_date),
    QUARTER(purchase_date)

ORDER BY sales_year, sales_quarter;

-- Yearly sales performance
SELECT
    YEAR(purchase_date) AS sales_year,
    ROUND(SUM(price), 2) AS total_gmv,
    COUNT(DISTINCT order_id) AS orders_with_items,
    SUM(item_quantity) AS items_sold,
    
    ROUND(SUM(freight_value), 2) AS total_freight,
    MIN(purchase_date) AS first_sales_date,
    MAX(purchase_date) AS last_sales_date
FROM fact_sales
WHERE order_status = 'delivered'
GROUP BY YEAR(purchase_date)
ORDER BY sales_year;

-- Cumulative monthly GMV

WITH monthly_sales AS (
    SELECT
        DATE_FORMAT(purchase_date, '%Y-%m') AS sales_month,
        SUM(price) AS monthly_gmv
    FROM fact_sales
    WHERE order_status = 'delivered'
    GROUP BY DATE_FORMAT(purchase_date, '%Y-%m')
)

SELECT
    sales_month,
    ROUND(monthly_gmv, 2) AS monthly_gmv,

    ROUND(
        SUM(monthly_gmv) OVER (
            ORDER BY sales_month
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND CURRENT ROW
        ), 2
    ) AS cumulative_gmv

FROM monthly_sales

ORDER BY sales_month;

-- Rank months based on GMV

WITH monthly_sales AS (
    SELECT
        DATE_FORMAT(purchase_date, '%Y-%m') AS sales_month,
        SUM(price) AS monthly_gmv
    FROM fact_sales
    WHERE order_status = 'delivered'
    GROUP BY DATE_FORMAT(purchase_date, '%Y-%m')
)

SELECT
    sales_month,
    ROUND(monthly_gmv, 2) AS monthly_gmv,

    DENSE_RANK() OVER (
        ORDER BY monthly_gmv DESC
    ) AS sales_rank,

    ROUND(
        monthly_gmv * 100.0 /
        NULLIF(SUM(monthly_gmv) OVER (), 0),
        2
    ) AS sales_contribution_percentage

FROM monthly_sales
ORDER BY sales_rank, sales_month;

-- Sales performance by day of week

SELECT
    d.day_name,
    ROUND(SUM(s.price), 2) AS total_gmv,
    COUNT(DISTINCT s.order_id) AS orders_with_items,
    SUM(s.item_quantity) AS items_sold,

    COUNT(DISTINCT s.purchase_date) AS active_sales_days,

    ROUND(
        SUM(s.price) /
        NULLIF(COUNT(DISTINCT s.purchase_date), 0),
        2
    ) AS average_gmv_per_active_day

FROM fact_sales s

INNER JOIN dim_date d
    ON s.purchase_date = d.date

WHERE s.order_status = 'delivered'

GROUP BY d.day_name

ORDER BY average_gmv_per_active_day DESC;