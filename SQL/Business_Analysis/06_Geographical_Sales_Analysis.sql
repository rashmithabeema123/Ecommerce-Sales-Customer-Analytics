USE ecommerce_analytics_model;

-- State-wise sales performance

SELECT
    c.customer_state,
    ROUND(SUM(s.price), 2) AS total_gmv,
    COUNT(DISTINCT s.order_id) AS total_orders,
    COUNT(DISTINCT c.customer_unique_id) AS unique_customers,
    SUM(s.item_quantity) AS items_sold,
    ROUND(SUM(s.freight_value), 2) AS total_freight

FROM fact_sales s

INNER JOIN dim_customer c
    ON s.customer_id = c.customer_id

WHERE s.order_status = 'delivered'

GROUP BY c.customer_state

ORDER BY total_gmv DESC;

-- Top 10 cities by GMV

SELECT
    c.customer_city,
    c.customer_state,
    ROUND(SUM(s.price), 2) AS total_gmv,
    COUNT(DISTINCT s.order_id) AS total_orders,
    COUNT(DISTINCT c.customer_unique_id) AS unique_customers,
    SUM(s.item_quantity) AS items_sold

FROM fact_sales s

INNER JOIN dim_customer c
    ON s.customer_id = c.customer_id

WHERE s.order_status = 'delivered'

GROUP BY
    c.customer_city,
    c.customer_state

ORDER BY total_gmv DESC,
         c.customer_state,
         c.customer_city

LIMIT 10;

-- State sales contribution

WITH state_sales AS (
    SELECT
        c.customer_state,
        SUM(s.price) AS total_gmv

    FROM fact_sales s

    INNER JOIN dim_customer c
        ON s.customer_id = c.customer_id

    WHERE s.order_status = 'delivered'

    GROUP BY c.customer_state
)

SELECT
    customer_state,
    ROUND(total_gmv, 2) AS total_gmv,

    DENSE_RANK() OVER (
        ORDER BY total_gmv DESC
    ) AS sales_rank,

    ROUND(
        total_gmv * 100.0 /
        NULLIF(SUM(total_gmv) OVER (), 0),
        2
    ) AS sales_contribution_percentage

FROM state_sales

ORDER BY sales_rank, customer_state;

-- Average order value by customer state

WITH order_sales AS (
    SELECT
        order_id,
        SUM(price) AS order_gmv

    FROM fact_sales

    WHERE order_status = 'delivered'

    GROUP BY order_id
)

SELECT
    c.customer_state,

    COUNT(DISTINCT o.order_id) AS delivered_orders,

    ROUND(
        SUM(COALESCE(s.order_gmv, 0)), 2
    ) AS total_gmv,

    ROUND(
        SUM(COALESCE(s.order_gmv, 0)) /
        NULLIF(COUNT(DISTINCT o.order_id), 0),
        2
    ) AS average_order_value

FROM fact_orders o

INNER JOIN dim_customer c
    ON o.customer_id = c.customer_id

LEFT JOIN order_sales s
    ON o.order_id = s.order_id

WHERE o.order_status = 'delivered'

GROUP BY c.customer_state

ORDER BY average_order_value DESC;

-- Regional product category preferences

WITH regional_category_sales AS (
    SELECT
        c.customer_state,
        p.product_category_name_english AS category,
        SUM(s.price) AS total_gmv,
        SUM(s.item_quantity) AS items_sold

    FROM fact_sales s

    INNER JOIN dim_customer c
        ON s.customer_id = c.customer_id

    INNER JOIN dim_product p
        ON s.product_id = p.product_id

    WHERE s.order_status = 'delivered'

    GROUP BY
        c.customer_state,
        p.product_category_name_english
),

ranked_categories AS (
    SELECT
        *,

        ROW_NUMBER() OVER (
            PARTITION BY customer_state
            ORDER BY total_gmv DESC, category
        ) AS category_rank

    FROM regional_category_sales
)

SELECT
    customer_state,
    category,
    ROUND(total_gmv, 2) AS total_gmv,
    items_sold,
    category_rank

FROM ranked_categories

WHERE category_rank <= 3

ORDER BY customer_state, category_rank;

-- Freight charges by customer state

SELECT
    c.customer_state,
    COUNT(DISTINCT s.order_id) AS orders_with_items,
    ROUND(SUM(s.price), 2) AS total_gmv,
    ROUND(SUM(s.freight_value), 2) AS total_freight,

    ROUND(
        SUM(s.freight_value) /
        NULLIF(COUNT(DISTINCT s.order_id), 0),
        2
    ) AS average_freight_per_order,

    ROUND(
        SUM(s.freight_value) * 100.0 /
        NULLIF(SUM(s.price), 0),
        2
    ) AS freight_to_product_ratio

FROM fact_sales s

INNER JOIN dim_customer c
    ON s.customer_id = c.customer_id

WHERE s.order_status = 'delivered'

GROUP BY c.customer_state

ORDER BY freight_to_product_ratio DESC;

-- Geographical sales integrity validation

WITH regional_sales AS (
    SELECT
        c.customer_state,
        SUM(s.price) AS total_gmv

    FROM fact_sales s

    INNER JOIN dim_customer c
        ON s.customer_id = c.customer_id

    WHERE s.order_status = 'delivered'

    GROUP BY c.customer_state
),

regional_total AS (
    SELECT SUM(total_gmv) AS regional_gmv
    FROM regional_sales
),

overall_total AS (
    SELECT SUM(price) AS overall_gmv
    FROM fact_sales
    WHERE order_status = 'delivered'
)

SELECT
    regional_gmv,
    overall_gmv,

    ROUND(
        regional_gmv - overall_gmv, 2
    ) AS difference,

    CASE
        WHEN regional_gmv = overall_gmv
            THEN 'Passed'
        ELSE 'Failed'
    END AS validation_status

FROM regional_total
CROSS JOIN overall_total;