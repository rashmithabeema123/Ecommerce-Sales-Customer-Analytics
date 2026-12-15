USE ecommerce_analytics_model;

-- Monthly customer cohort retention

WITH customer_activity AS (
    SELECT DISTINCT
        c.customer_unique_id,

        CAST(
            DATE_FORMAT(o.purchase_date, '%Y-%m-01')
            AS DATE
        ) AS activity_month

    FROM fact_orders o

    INNER JOIN dim_customer c
        ON o.customer_id = c.customer_id

    WHERE o.order_status = 'delivered'
),

customer_cohorts AS (
    SELECT
        customer_unique_id,
        MIN(activity_month) AS cohort_month

    FROM customer_activity

    GROUP BY customer_unique_id
),

cohort_sizes AS (
    SELECT
        cohort_month,
        COUNT(*) AS cohort_size

    FROM customer_cohorts

    GROUP BY cohort_month
),

cohort_activity AS (
    SELECT
        c.cohort_month,

        TIMESTAMPDIFF(
            MONTH,
            c.cohort_month,
            a.activity_month
        ) AS month_number,

        COUNT(DISTINCT a.customer_unique_id)
            AS active_customers

    FROM customer_activity a

    INNER JOIN customer_cohorts c
        ON a.customer_unique_id = c.customer_unique_id

    GROUP BY c.cohort_month, month_number
)

SELECT
    a.cohort_month,
    a.month_number,
    s.cohort_size,
    a.active_customers,

    ROUND(
        a.active_customers * 100.0 /
        NULLIF(s.cohort_size, 0),
        2
    ) AS retention_rate

FROM cohort_activity a

INNER JOIN cohort_sizes s
    ON a.cohort_month = s.cohort_month

ORDER BY a.cohort_month, a.month_number;

-- Customer Pareto analysis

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

ranked_customers AS (
    SELECT
        *,

        ROW_NUMBER() OVER (
            ORDER BY total_spending DESC,
                     customer_unique_id
        ) AS customer_rank,

        COUNT(*) OVER () AS total_customers

    FROM customer_sales
)

SELECT
    COUNT(*) AS total_customers,

    SUM(
        CASE
            WHEN customer_rank <=
                CEIL(total_customers * 0.20)
            THEN 1 ELSE 0
        END
    ) AS top_20_percent_customers,

    ROUND(SUM(total_spending), 2)
        AS overall_gmv,

    ROUND(
        SUM(
            CASE
                WHEN customer_rank <=
                    CEIL(total_customers * 0.20)
                THEN total_spending
                ELSE 0
            END
        ), 2
    ) AS top_customers_gmv,

    ROUND(
        SUM(
            CASE
                WHEN customer_rank <=
                    CEIL(total_customers * 0.20)
                THEN total_spending
                ELSE 0
            END
        ) * 100.0 /
        NULLIF(SUM(total_spending), 0),
        2
    ) AS sales_contribution_percentage

FROM ranked_customers;

-- Frequently purchased category combinations

WITH order_categories AS (
    SELECT DISTINCT
        s.order_id,
        p.product_category_name_english AS category

    FROM fact_sales s

    INNER JOIN dim_product p
        ON s.product_id = p.product_id

    WHERE s.order_status = 'delivered'
        AND p.product_category_name_english <> 'unknown'
)

SELECT
    a.category AS category_a,
    b.category AS category_b,

    COUNT(*) AS orders_purchased_together

FROM order_categories a

INNER JOIN order_categories b
    ON a.order_id = b.order_id
    AND a.category < b.category

GROUP BY
    a.category,
    b.category

ORDER BY orders_purchased_together DESC,
         category_a,
         category_b

LIMIT 20;

-- Three-month moving average GMV

WITH calendar_months AS (
    SELECT DISTINCT
        DATE_FORMAT(date, '%Y-%m') AS sales_month
    FROM dim_date
),

monthly_sales AS (
    SELECT
        DATE_FORMAT(purchase_date, '%Y-%m')
            AS sales_month,

        SUM(price) AS monthly_gmv

    FROM fact_sales

    WHERE order_status = 'delivered'

    GROUP BY DATE_FORMAT(purchase_date, '%Y-%m')
),

monthly_series AS (
    SELECT
        c.sales_month,
        COALESCE(s.monthly_gmv, 0) AS monthly_gmv

    FROM calendar_months c

    LEFT JOIN monthly_sales s
        ON c.sales_month = s.sales_month

    WHERE c.sales_month > (
        SELECT MIN(sales_month) FROM monthly_sales
    )

    AND c.sales_month < (
        SELECT MAX(sales_month) FROM monthly_sales
    )
)

SELECT
    sales_month,
    ROUND(monthly_gmv, 2) AS monthly_gmv,

    CASE
        WHEN COUNT(*) OVER (
            ORDER BY sales_month
            ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
        ) = 3

        THEN ROUND(
            AVG(monthly_gmv) OVER (
                ORDER BY sales_month
                ROWS BETWEEN 2 PRECEDING AND CURRENT ROW
            ), 2
        )

        ELSE NULL
    END AS three_month_moving_average

FROM monthly_series

ORDER BY sales_month;

-- Year-over-year monthly GMV comparison

WITH monthly_sales AS (
    SELECT
        YEAR(purchase_date) AS sales_year,
        MONTH(purchase_date) AS sales_month,
        SUM(price) AS total_gmv

    FROM fact_sales

    WHERE order_status = 'delivered'

    GROUP BY
        YEAR(purchase_date),
        MONTH(purchase_date)
),

tagged_months AS (
    SELECT
        *,

        ROW_NUMBER() OVER (
            ORDER BY sales_year, sales_month
        ) AS month_rank,

        COUNT(*) OVER () AS total_months

    FROM monthly_sales
)

SELECT
    c.sales_year,
    c.sales_month,

    ROUND(c.total_gmv, 2) AS current_year_gmv,

    ROUND(p.total_gmv, 2) AS previous_year_gmv,

    ROUND(
        (c.total_gmv - p.total_gmv) * 100.0 /
        NULLIF(p.total_gmv, 0),
        2
    ) AS yoy_growth_percentage

FROM tagged_months c

INNER JOIN tagged_months p
    ON c.sales_year = p.sales_year + 1
    AND c.sales_month = p.sales_month

WHERE c.month_rank NOT IN (1, c.total_months)
    AND p.month_rank NOT IN (1, p.total_months)

ORDER BY c.sales_year, c.sales_month;

-- Customer cohort integrity validation

WITH customer_cohorts AS (
    SELECT
        c.customer_unique_id,

        MIN(
            DATE_FORMAT(o.purchase_date, '%Y-%m')
        ) AS cohort_month

    FROM fact_orders o

    INNER JOIN dim_customer c
        ON o.customer_id = c.customer_id

    WHERE o.order_status = 'delivered'

    GROUP BY c.customer_unique_id
),

cohort_summary AS (
    SELECT
        cohort_month,
        COUNT(*) AS cohort_size

    FROM customer_cohorts

    GROUP BY cohort_month
),

validation AS (
    SELECT
        (
            SELECT COUNT(DISTINCT c.customer_unique_id)

            FROM fact_orders o

            INNER JOIN dim_customer c
                ON o.customer_id = c.customer_id

            WHERE o.order_status = 'delivered'
        ) AS expected_customers,

        (
            SELECT SUM(cohort_size)
            FROM cohort_summary
        ) AS actual_customers
)

SELECT
    expected_customers,
    actual_customers,

    actual_customers - expected_customers
        AS difference,

    CASE
        WHEN expected_customers = actual_customers
            THEN 'Passed'
        ELSE 'Failed'
    END AS validation_status

FROM validation;