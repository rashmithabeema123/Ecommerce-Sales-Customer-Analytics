USE ecommerce_analytics_model;

-- Review score distribution

SELECT
    review_score,
    COUNT(*) AS total_reviews,

    ROUND(
        COUNT(*) * 100.0 /
        NULLIF(SUM(COUNT(*)) OVER (), 0),
        2
    ) AS review_percentage

FROM fact_reviews

WHERE order_status = 'delivered'
    AND review_score BETWEEN 1 AND 5

GROUP BY review_score

ORDER BY review_score;

-- Customer satisfaction overview

SELECT
    COUNT(*) AS total_valid_reviews,

    ROUND(AVG(review_score), 2)
        AS average_review_score,

    SUM(CASE WHEN review_score >= 4
        THEN 1 ELSE 0 END) AS positive_reviews,

    SUM(CASE WHEN review_score = 3
        THEN 1 ELSE 0 END) AS neutral_reviews,

    SUM(CASE WHEN review_score <= 2
        THEN 1 ELSE 0 END) AS negative_reviews,

    ROUND(
        SUM(CASE WHEN review_score >= 4
            THEN 1 ELSE 0 END) * 100.0 /
        NULLIF(COUNT(*), 0),
        2
    ) AS positive_review_rate,

    ROUND(
        SUM(CASE WHEN review_score <= 2
            THEN 1 ELSE 0 END) * 100.0 /
        NULLIF(COUNT(*), 0),
        2
    ) AS negative_review_rate

FROM fact_reviews

WHERE order_status = 'delivered'
    AND review_score BETWEEN 1 AND 5;
    
    -- Rating-based sentiment distribution

SELECT
    review_sentiment,
    COUNT(*) AS total_reviews,

    ROUND(AVG(review_score), 2)
        AS average_review_score,

    ROUND(
        COUNT(*) * 100.0 /
        NULLIF(SUM(COUNT(*)) OVER (), 0),
        2
    ) AS sentiment_percentage

FROM fact_reviews

WHERE order_status = 'delivered'
    AND review_score BETWEEN 1 AND 5

GROUP BY review_sentiment

ORDER BY total_reviews DESC;

-- Monthly customer satisfaction

SELECT
    DATE_FORMAT(purchase_date, '%Y-%m')
        AS purchase_month,

    COUNT(*) AS total_reviews,

    ROUND(AVG(review_score), 2)
        AS average_review_score,

    ROUND(
        SUM(CASE WHEN review_score >= 4
            THEN 1 ELSE 0 END) * 100.0 /
        NULLIF(COUNT(*), 0),
        2
    ) AS positive_review_rate,

    ROUND(
        SUM(CASE WHEN review_score <= 2
            THEN 1 ELSE 0 END) * 100.0 /
        NULLIF(COUNT(*), 0),
        2
    ) AS negative_review_rate

FROM fact_reviews

WHERE order_status = 'delivered'
    AND review_score BETWEEN 1 AND 5

GROUP BY DATE_FORMAT(purchase_date, '%Y-%m')

ORDER BY purchase_month;

-- Delivery performance and customer ratings

WITH order_reviews AS (
    SELECT
        order_id,
        AVG(review_score) AS average_order_review

    FROM fact_reviews

    WHERE order_status = 'delivered'
        AND review_score BETWEEN 1 AND 5

    GROUP BY order_id
)

SELECT
    o.delivery_status,

    COUNT(*) AS total_reviewed_orders,

    ROUND(
        AVG(r.average_order_review), 2
    ) AS average_review_score,

    ROUND(
        AVG(o.delivery_duration_days), 2
    ) AS average_delivery_days

FROM fact_orders o

INNER JOIN order_reviews r
    ON o.order_id = r.order_id

WHERE o.order_status = 'delivered'
    AND o.delivery_status IN ('On Time', 'Late')
    AND o.delivery_duration_days IS NOT NULL
    AND o.delivery_delay_days IS NOT NULL

GROUP BY o.delivery_status;

-- Customer ratings associated with categories

WITH order_categories AS (
    SELECT DISTINCT
        s.order_id,
        p.product_category_name_english AS category

    FROM fact_sales s

    INNER JOIN dim_product p
        ON s.product_id = p.product_id

    WHERE s.order_status = 'delivered'
),

order_reviews AS (
    SELECT
        order_id,
        AVG(review_score) AS average_order_review

    FROM fact_reviews

    WHERE order_status = 'delivered'
        AND review_score BETWEEN 1 AND 5

    GROUP BY order_id
)

SELECT
    c.category,

    COUNT(*) AS total_reviewed_orders,

    ROUND(
        AVG(r.average_order_review), 2
    ) AS average_review_score

FROM order_categories c

INNER JOIN order_reviews r
    ON c.order_id = r.order_id

GROUP BY c.category

HAVING COUNT(*) >= 100

ORDER BY average_review_score ASC, c.category;

-- Regional customer satisfaction

SELECT
    c.customer_state,

    COUNT(*) AS total_reviews,

    ROUND(AVG(r.review_score), 2)
        AS average_review_score,

    ROUND(
        SUM(CASE WHEN r.review_score <= 2
            THEN 1 ELSE 0 END) * 100.0 /
        NULLIF(COUNT(*), 0),
        2
    ) AS negative_review_rate

FROM fact_reviews r

INNER JOIN dim_customer c
    ON r.customer_id = c.customer_id

WHERE r.order_status = 'delivered'
    AND r.review_score BETWEEN 1 AND 5

GROUP BY c.customer_state

HAVING COUNT(*) >= 100

ORDER BY average_review_score ASC;

-- Review classification validation

WITH review_summary AS (
    SELECT
        COUNT(*) AS total_valid_reviews,

        SUM(CASE WHEN review_sentiment = 'Positive'
            THEN 1 ELSE 0 END) AS positive_reviews,

        SUM(CASE WHEN review_sentiment = 'Neutral'
            THEN 1 ELSE 0 END) AS neutral_reviews,

        SUM(CASE WHEN review_sentiment = 'Negative'
            THEN 1 ELSE 0 END) AS negative_reviews,

        SUM(
            CASE
                WHEN review_sentiment <>
                    CASE
                        WHEN review_score >= 4
                            THEN 'Positive'
                        WHEN review_score = 3
                            THEN 'Neutral'
                        ELSE 'Negative'
                    END
                THEN 1 ELSE 0
            END
        ) AS classification_errors

    FROM fact_reviews

    WHERE order_status = 'delivered'
        AND review_score BETWEEN 1 AND 5
)

SELECT
    total_valid_reviews,
    positive_reviews,
    neutral_reviews,
    negative_reviews,
    classification_errors,

    CASE
        WHEN total_valid_reviews =
            positive_reviews +
            neutral_reviews +
            negative_reviews
        AND classification_errors = 0
        THEN 'Passed'
        ELSE 'Failed'
    END AS validation_status

FROM review_summary;