-- Step 5.5.1: Select Analytical Database
USE ecommerce_analytics_model;
SELECT DATABASE() AS active_database;

-- Step 5.5.2: Populate Customer Dimension

INSERT INTO ecommerce_analytics_model.dim_customer (
    customer_id,
    customer_unique_id,
    customer_city,
    customer_state,
    customer_zip_code_prefix
)

SELECT
    customer_id,
    customer_unique_id,
    customer_city,
    customer_state,
    customer_zip_code_prefix

FROM ecommerce_analytics.customers;

-- Step 5.5.3: Customer Dimension Validation

SELECT
    (SELECT COUNT(*)
     FROM ecommerce_analytics.customers)
     AS source_records,

    COUNT(*) AS dimension_records,

    COUNT(DISTINCT customer_id)
     AS unique_customer_keys,

    COUNT(DISTINCT customer_unique_id)
     AS unique_customers,

    SUM(
        CASE
            WHEN customer_id IS NULL
            OR customer_unique_id IS NULL
            THEN 1 ELSE 0
        END
    ) AS missing_customer_keys

FROM ecommerce_analytics_model.dim_customer;

-- Step 5.5.4.1: Product Pre-Insertion Validation

SELECT
    COUNT(*) AS source_products,

    COUNT(ct.product_category_name)
        AS matched_categories,
    SUM(
        CASE
            WHEN ct.product_category_name IS NULL
            THEN 1 ELSE 0
        END
    ) AS unmatched_categories,
    (SELECT COUNT(*)
     FROM ecommerce_analytics_model.dim_product)
        AS existing_dimension_records
FROM ecommerce_analytics.products p
LEFT JOIN ecommerce_analytics.category_translation ct
    ON p.product_category_name =
       ct.product_category_name;
       
       -- Step 5.5.4.2: Populate Product Dimension

INSERT INTO ecommerce_analytics_model.dim_product (
    product_id,
    product_category_name,
    product_category_name_english,
    product_weight_g,
    product_length_cm,
    product_height_cm,
    product_width_cm
)
SELECT
    p.product_id,
    p.product_category_name,
    ct.product_category_name_english,
    p.product_weight_g,
    p.product_length_cm,
    p.product_height_cm,
    p.product_width_cm
FROM ecommerce_analytics.products p
INNER JOIN ecommerce_analytics.category_translation ct
    ON p.product_category_name =
       ct.product_category_name;
       
       -- Step 5.5.5: Product Dimension Validation
SELECT
    (SELECT COUNT(*)
     FROM ecommerce_analytics.products)
        AS source_records,
    COUNT(*) AS dimension_records,
    COUNT(DISTINCT product_id)
        AS unique_product_keys,
    COUNT(DISTINCT product_category_name_english)
        AS unique_english_categories,
    SUM(
        CASE
            WHEN product_category_name_english IS NULL
            OR TRIM(product_category_name_english) = ''
            THEN 1 ELSE 0
        END
    ) AS missing_category_translations
FROM ecommerce_analytics_model.dim_product;


USE ecommerce_analytics_model;
SELECT DATABASE() AS active_database;

-- Verify Existing Dimension Records

SELECT 'dim_customer' AS table_name,
       COUNT(*) AS record_count
FROM ecommerce_analytics_model.dim_customer
UNION ALL
SELECT 'dim_product', COUNT(*)
FROM ecommerce_analytics_model.dim_product
UNION ALL
SELECT 'dim_seller', COUNT(*)
FROM ecommerce_analytics_model.dim_seller
UNION ALL
SELECT 'dim_date', COUNT(*)
FROM ecommerce_analytics_model.dim_date;

-- Step 5.5.6.1: Seller Pre-Insertion Validation

SELECT
    COUNT(*) AS source_sellers,
    COUNT(DISTINCT seller_id)
        AS unique_seller_keys,
    (SELECT COUNT(*)
     FROM ecommerce_analytics_model.dim_seller)
        AS existing_dimension_records
FROM ecommerce_analytics.sellers;

-- Step 5.5.6.2: Populate Seller Dimension

INSERT INTO ecommerce_analytics_model.dim_seller (
    seller_id,
    seller_city,
    seller_state,
    seller_zip_code_prefix
)
SELECT
    seller_id,
    seller_city,
    seller_state,
    seller_zip_code_prefix
FROM ecommerce_analytics.sellers;

-- Step 5.5.7: Seller Dimension Validation

SELECT
    (SELECT COUNT(*)
     FROM ecommerce_analytics.sellers)
        AS source_records,
    COUNT(*) AS dimension_records,
    COUNT(DISTINCT seller_id)
        AS unique_seller_keys,
    COUNT(DISTINCT seller_state)
        AS unique_seller_states,
    SUM(
        CASE
            WHEN seller_id IS NULL
            THEN 1 ELSE 0
        END
    ) AS missing_seller_keys
FROM ecommerce_analytics_model.dim_seller;

-- Step 5.5.8.1: Identify Calendar Date Range

SELECT
    MIN(DATE(order_purchase_timestamp))
        AS earliest_order_date,
    MAX(DATE(order_purchase_timestamp))
        AS latest_order_date,
    MAKEDATE(
        YEAR(MIN(order_purchase_timestamp)), 1
    ) AS calendar_start_date,
    MAKEDATE(
        YEAR(MAX(order_purchase_timestamp)), 1
    ) + INTERVAL 1 YEAR - INTERVAL 1 DAY
        AS calendar_end_date
FROM ecommerce_analytics.orders;

-- Step 5.5.8.2: Date Dimension Pre-Insertion Check

SELECT
    COUNT(*) AS existing_date_records,
    CASE
        WHEN COUNT(*) = 0 THEN 'Passed'
        ELSE 'Failed'
    END AS validation_status
FROM ecommerce_analytics_model.dim_date;

-- Step 5.5.8.3: Populate Date Dimension

INSERT INTO ecommerce_analytics_model.dim_date (
    `date`,
    `year`,
    `quarter`,
    month_number,
    month_name,
    week_number,
    `day`,
    day_name
)

WITH digits AS (

    SELECT 0 AS n
    UNION ALL SELECT 1
    UNION ALL SELECT 2
    UNION ALL SELECT 3
    UNION ALL SELECT 4
    UNION ALL SELECT 5
    UNION ALL SELECT 6
    UNION ALL SELECT 7
    UNION ALL SELECT 8
    UNION ALL SELECT 9

),

numbers AS (

    SELECT
        d1.n +
        d2.n * 10 +
        d3.n * 100 +
        d4.n * 1000 AS day_offset

    FROM digits d1
    CROSS JOIN digits d2
    CROSS JOIN digits d3
    CROSS JOIN digits d4

),

date_range AS (

    SELECT
        MAKEDATE(
            YEAR(MIN(order_purchase_timestamp)), 1
        ) AS start_date,

        MAKEDATE(
            YEAR(MAX(order_purchase_timestamp)), 1
        ) + INTERVAL 1 YEAR - INTERVAL 1 DAY
            AS end_date

    FROM ecommerce_analytics.orders

),

calendar AS (

    SELECT
        DATE_ADD(
            r.start_date,
            INTERVAL n.day_offset DAY
        ) AS calendar_date
    FROM numbers n
    CROSS JOIN date_range r
    WHERE n.day_offset <=
          DATEDIFF(r.end_date, r.start_date)
)
SELECT
    calendar_date,
    YEAR(calendar_date),
    QUARTER(calendar_date),
    MONTH(calendar_date),
    MONTHNAME(calendar_date),
    WEEK(calendar_date, 3),
    DAY(calendar_date),
    DAYNAME(calendar_date)
FROM calendar
ORDER BY calendar_date;

-- Step 5.5.9.1: Preview Date Dimension

SELECT *
FROM ecommerce_analytics_model.dim_date
ORDER BY `date`
LIMIT 10;

-- Step 5.5.9.2: Date Dimension Completeness

SELECT
    COUNT(*) AS total_calendar_days,

    COUNT(DISTINCT `date`)
        AS unique_calendar_dates,

    MIN(`date`) AS start_date,

    MAX(`date`) AS end_date,

    DATEDIFF(MAX(`date`), MIN(`date`)) + 1
        AS expected_calendar_days,

    DATEDIFF(MAX(`date`), MIN(`date`)) + 1
        - COUNT(DISTINCT `date`)
        AS missing_calendar_days,

    COUNT(DISTINCT `year`)
        AS total_years

FROM ecommerce_analytics_model.dim_date;

-- Step 5.5.9.3: Yearly Calendar Distribution

SELECT
    `year`,
    COUNT(*) AS total_days,
    COUNT(DISTINCT month_number) AS total_months,
    COUNT(DISTINCT `quarter`) AS total_quarters
FROM ecommerce_analytics_model.dim_date
GROUP BY `year`
ORDER BY `year`;