-- Step 5.6.1: Select Analytical Database
USE ecommerce_analytics_model;
SELECT DATABASE() AS active_database;

-- Step 5.6.2: Create Sales Fact Table

CREATE TABLE ecommerce_analytics_model.fact_sales (
    order_id CHAR(32) NOT NULL,
    order_item_id INT NOT NULL,
    customer_id CHAR(32) NOT NULL,
    product_id CHAR(32) NOT NULL,
    seller_id CHAR(32) NOT NULL,
    purchase_date DATE NOT NULL,
    order_status VARCHAR(50) NOT NULL,
    shipping_limit_date DATETIME NOT NULL,
    price DECIMAL(12,2) NOT NULL,
    freight_value DECIMAL(12,2) NOT NULL,
    total_item_value DECIMAL(13,2) NOT NULL,
    item_quantity INT NOT NULL,
    PRIMARY KEY (order_id, order_item_id),
    CONSTRAINT fk_sales_customer
        FOREIGN KEY (customer_id)
        REFERENCES dim_customer(customer_id),
    CONSTRAINT fk_sales_product
        FOREIGN KEY (product_id)
        REFERENCES dim_product(product_id),
    CONSTRAINT fk_sales_seller
        FOREIGN KEY (seller_id)
        REFERENCES dim_seller(seller_id),
    CONSTRAINT fk_sales_date
        FOREIGN KEY (purchase_date)
        REFERENCES dim_date(`date`)
) ENGINE = InnoDB
DEFAULT CHARSET = utf8mb4
COLLATE = utf8mb4_0900_ai_ci;

-- Step 5.6.3: Create Orders Fact Table

CREATE TABLE ecommerce_analytics_model.fact_orders (

    order_id CHAR(32) NOT NULL,
    customer_id CHAR(32) NOT NULL,
    purchase_date DATE NOT NULL,
    order_status VARCHAR(50) NOT NULL,
    order_purchase_timestamp DATETIME NOT NULL,
    order_approved_at DATETIME NULL,
    order_delivered_carrier_date DATETIME NULL,
    order_delivered_customer_date DATETIME NULL,
    order_estimated_delivery_date DATETIME NOT NULL,
    date_quality_flag VARCHAR(50) NOT NULL,
    delivery_duration_days DECIMAL(10,2) NULL,
    delivery_delay_days INT NULL,
    delivery_status VARCHAR(30) NOT NULL,
    order_count INT NOT NULL,

    PRIMARY KEY (order_id),

    CONSTRAINT fk_orders_customer
        FOREIGN KEY (customer_id)
        REFERENCES dim_customer(customer_id),

    CONSTRAINT fk_orders_date
        FOREIGN KEY (purchase_date)
        REFERENCES dim_date(`date`)

) ENGINE = InnoDB
DEFAULT CHARSET = utf8mb4
COLLATE = utf8mb4_0900_ai_ci;

-- Step 5.6.4: Create Payments Fact Table

CREATE TABLE ecommerce_analytics_model.fact_payments (
    order_id CHAR(32) NOT NULL,
    payment_sequential INT NOT NULL,
    customer_id CHAR(32) NOT NULL,
    purchase_date DATE NOT NULL,
    order_status VARCHAR(50) NOT NULL,
    payment_type VARCHAR(50) NOT NULL,
    payment_installments INT NOT NULL,
    payment_value DECIMAL(12,2) NOT NULL,
    PRIMARY KEY (order_id, payment_sequential),
    CONSTRAINT fk_payments_customer
        FOREIGN KEY (customer_id)
        REFERENCES dim_customer(customer_id),
    CONSTRAINT fk_payments_date
        FOREIGN KEY (purchase_date)
        REFERENCES dim_date(`date`)
) ENGINE = InnoDB
DEFAULT CHARSET = utf8mb4
COLLATE = utf8mb4_0900_ai_ci;

-- Step 5.6.5: Create Reviews Fact Table

CREATE TABLE ecommerce_analytics_model.fact_reviews (
    review_row_id BIGINT UNSIGNED NOT NULL,
    review_id CHAR(32) NOT NULL,
    order_id CHAR(32) NOT NULL,
    customer_id CHAR(32) NOT NULL,
    purchase_date DATE NOT NULL,
    order_status VARCHAR(50) NOT NULL,
    review_score TINYINT NOT NULL,
    review_comment_title TEXT NULL,
    review_comment_message TEXT NULL,
    review_creation_date DATETIME NOT NULL,
    review_answer_timestamp DATETIME NOT NULL,
    review_sentiment VARCHAR(20) NOT NULL,
    PRIMARY KEY (review_row_id),
    CONSTRAINT fk_reviews_customer
        FOREIGN KEY (customer_id)
        REFERENCES dim_customer(customer_id),
    CONSTRAINT fk_reviews_date
        FOREIGN KEY (purchase_date)
        REFERENCES dim_date(`date`)
) ENGINE = InnoDB
DEFAULT CHARSET = utf8mb4
COLLATE = utf8mb4_0900_ai_ci;

-- Step 5.6.6: Verify Fact Tables

SELECT
    TABLE_NAME AS table_name,
    ENGINE AS storage_engine,
    TABLE_COLLATION AS table_collation
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = 'ecommerce_analytics_model'
AND TABLE_TYPE = 'BASE TABLE'
ORDER BY TABLE_NAME;