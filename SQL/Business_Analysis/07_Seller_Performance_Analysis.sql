USE ecommerce_analytics_model;

-- Seller performance overview

SELECT
    COUNT(DISTINCT d.seller_id) AS total_sellers,

    COUNT(DISTINCT s.seller_id) AS active_sellers,

    COUNT(DISTINCT d.seller_id) -
    COUNT(DISTINCT s.seller_id) AS sellers_without_delivered_sales,

    ROUND(SUM(s.price), 2) AS total_gmv,

    SUM(s.item_quantity) AS total_items_sold

FROM dim_seller d

LEFT JOIN fact_sales s
    ON d.seller_id = s.seller_id
    AND s.order_status = 'delivered';
    
    -- Top-performing sellers

SELECT
    s.seller_id,
    d.seller_city,
    d.seller_state,
    ROUND(SUM(s.price), 2) AS total_gmv,
    COUNT(DISTINCT s.order_id) AS total_orders,
    SUM(s.item_quantity) AS items_sold,
    COUNT(DISTINCT s.product_id) AS unique_products

FROM fact_sales s

INNER JOIN dim_seller d
    ON s.seller_id = d.seller_id

WHERE s.order_status = 'delivered'

GROUP BY
    s.seller_id,
    d.seller_city,
    d.seller_state

ORDER BY total_gmv DESC, s.seller_id

LIMIT 10;

-- Seller ranking and contribution

WITH seller_sales AS (
    SELECT
        seller_id,
        SUM(price) AS total_gmv,
        SUM(item_quantity) AS items_sold

    FROM fact_sales

    WHERE order_status = 'delivered'

    GROUP BY seller_id
)

SELECT
    seller_id,
    ROUND(total_gmv, 2) AS total_gmv,
    items_sold,

    DENSE_RANK() OVER (
        ORDER BY total_gmv DESC
    ) AS seller_rank,

    ROUND(
        total_gmv * 100.0 /
        NULLIF(SUM(total_gmv) OVER (), 0),
        2
    ) AS sales_contribution_percentage

FROM seller_sales

ORDER BY seller_rank, seller_id;

-- Seller geographical performance

SELECT
    d.seller_state,

    COUNT(DISTINCT d.seller_id) AS total_sellers,

    COUNT(DISTINCT s.seller_id) AS active_sellers,

    ROUND(
        COALESCE(SUM(s.price), 0), 2
    ) AS total_gmv,

    COALESCE(
        SUM(s.item_quantity), 0
    ) AS items_sold,

    ROUND(
        SUM(s.price) /
        NULLIF(COUNT(DISTINCT s.seller_id), 0),
        2
    ) AS average_sales_per_active_seller

FROM dim_seller d

LEFT JOIN fact_sales s
    ON d.seller_id = s.seller_id
    AND s.order_status = 'delivered'

GROUP BY d.seller_state

ORDER BY total_gmv DESC;

-- Seller performance segmentation

WITH seller_sales AS (
    SELECT
        d.seller_id,
        COALESCE(SUM(s.price), 0) AS total_gmv,
        COUNT(s.order_id) AS sales_records

    FROM dim_seller d

    LEFT JOIN fact_sales s
        ON d.seller_id = s.seller_id
        AND s.order_status = 'delivered'

    GROUP BY d.seller_id
),

seller_segments AS (
    SELECT
        *,

        CASE
            WHEN sales_records = 0
                THEN 'No Delivered Sales'
            WHEN total_gmv >= 10000
                THEN 'High Performing'
            WHEN total_gmv >= 1000
                THEN 'Medium Performing'
            ELSE 'Low Performing'
        END AS seller_segment

    FROM seller_sales
)

SELECT
    seller_segment,
    COUNT(*) AS total_sellers,
    ROUND(SUM(total_gmv), 2) AS total_gmv,
    ROUND(AVG(total_gmv), 2) AS average_seller_gmv,

    ROUND(
        COUNT(*) * 100.0 /
        NULLIF(SUM(COUNT(*)) OVER (), 0),
        2
    ) AS seller_percentage

FROM seller_segments

GROUP BY seller_segment

ORDER BY total_gmv DESC;

-- Seller sales concentration analysis

WITH seller_sales AS (
    SELECT
        seller_id,
        SUM(price) AS total_gmv

    FROM fact_sales

    WHERE order_status = 'delivered'

    GROUP BY seller_id
),

ranked_sellers AS (
    SELECT
        *,

        ROW_NUMBER() OVER (
            ORDER BY total_gmv DESC, seller_id
        ) AS seller_rank,

        COUNT(*) OVER () AS total_sellers

    FROM seller_sales
)

SELECT
    COUNT(*) AS total_active_sellers,

    SUM(
        CASE
            WHEN seller_rank <= CEIL(total_sellers * 0.10)
                THEN 1
            ELSE 0
        END
    ) AS top_10_percent_sellers,

    ROUND(SUM(total_gmv), 2) AS overall_gmv,

    ROUND(
        SUM(
            CASE
                WHEN seller_rank <= CEIL(total_sellers * 0.10)
                    THEN total_gmv
                ELSE 0
            END
        ), 2
    ) AS top_sellers_gmv,

    ROUND(
        SUM(
            CASE
                WHEN seller_rank <= CEIL(total_sellers * 0.10)
                    THEN total_gmv
                ELSE 0
            END
        ) * 100.0 /
        NULLIF(SUM(total_gmv), 0),
        2
    ) AS top_sellers_sales_contribution

FROM ranked_sellers;

-- Validate seller sales totals

WITH seller_sales AS (
    SELECT
        d.seller_id,
        SUM(s.price) AS total_gmv

    FROM fact_sales s

    INNER JOIN dim_seller d
        ON s.seller_id = d.seller_id

    WHERE s.order_status = 'delivered'

    GROUP BY d.seller_id
),

seller_total AS (
    SELECT SUM(total_gmv) AS seller_gmv
    FROM seller_sales
),

overall_total AS (
    SELECT SUM(price) AS overall_gmv
    FROM fact_sales
    WHERE order_status = 'delivered'
)

SELECT
    seller_gmv,
    overall_gmv,

    ROUND(
        seller_gmv - overall_gmv, 2
    ) AS difference,

    CASE
        WHEN seller_gmv = overall_gmv
            THEN 'Passed'
        ELSE 'Failed'
    END AS validation_status

FROM seller_total
CROSS JOIN overall_total;