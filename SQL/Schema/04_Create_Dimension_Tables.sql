-- Step 5.4.1: Select Analytical Database

USE ecommerce_analytics_model;
SELECT DATABASE() AS active_database;

-- Step 5.4.2: Create Customer Dimension

CREATE TABLE ecommerce_analytics_model.dim_customer (

    customer_id CHAR(32) NOT NULL,
    customer_unique_id CHAR(32) NOT NULL,
    customer_city VARCHAR(150) NOT NULL,
    customer_state CHAR(2) NOT NULL,
    customer_zip_code_prefix CHAR(5) NOT NULL,

    PRIMARY KEY (customer_id)
) ENGINE = InnoDB
DEFAULT CHARSET = utf8mb4
COLLATE = utf8mb4_0900_ai_ci;

-- Step 5.4.3: Create Product Dimension

CREATE TABLE ecommerce_analytics_model.dim_product (

    product_id CHAR(32) NOT NULL,
    product_category_name VARCHAR(255) NOT NULL,
    product_category_name_english VARCHAR(255) NOT NULL,
    product_weight_g INT NULL,
    product_length_cm INT NULL,
    product_height_cm INT NULL,
    product_width_cm INT NULL,

    PRIMARY KEY (product_id)

) ENGINE = InnoDB
DEFAULT CHARSET = utf8mb4
COLLATE = utf8mb4_0900_ai_ci;

-- Step 5.4.4: Create Seller Dimension

CREATE TABLE ecommerce_analytics_model.dim_seller (

    seller_id CHAR(32) NOT NULL,
    seller_city VARCHAR(150) NOT NULL,
    seller_state CHAR(2) NOT NULL,
    seller_zip_code_prefix CHAR(5) NOT NULL,

    PRIMARY KEY (seller_id)

) ENGINE = InnoDB
DEFAULT CHARSET = utf8mb4
COLLATE = utf8mb4_0900_ai_ci;

-- Step 5.4.5: Create Date Dimension

CREATE TABLE ecommerce_analytics_model.dim_date (

    `date` DATE NOT NULL,
    `year` SMALLINT NOT NULL,
    `quarter` TINYINT NOT NULL,
    month_number TINYINT NOT NULL,
    month_name VARCHAR(15) NOT NULL,
    week_number TINYINT NOT NULL,
    `day` TINYINT NOT NULL,
    day_name VARCHAR(15) NOT NULL,

    PRIMARY KEY (`date`)

) ENGINE = InnoDB
DEFAULT CHARSET = utf8mb4
COLLATE = utf8mb4_0900_ai_ci;

-- Step 5.4.6: Verify Dimension Tables

SELECT
    TABLE_NAME AS table_name,
    ENGINE AS storage_engine,
    TABLE_COLLATION AS table_collation
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = 'ecommerce_analytics_model'
AND TABLE_TYPE = 'BASE TABLE'
ORDER BY TABLE_NAME;

