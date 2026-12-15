-- Project: E-Commerce Sales & Customer Analytics
-- Phase: Database Development
-- Purpose: Create database tables

USE ecommerce_analytics;

SELECT DATABASE() AS active_database;

SHOW TABLES;

-- Table 1: Category Translation

CREATE TABLE category_translation (

    product_category_name VARCHAR(255) NOT NULL,

    product_category_name_english VARCHAR(255) NOT NULL,

    PRIMARY KEY (product_category_name)

) ENGINE = InnoDB
DEFAULT CHARSET = utf8mb4
COLLATE = utf8mb4_0900_ai_ci;

DESCRIBE category_translation;

SELECT COUNT(*) AS total_records
FROM category_translation;

-- Table 2: Customers

CREATE TABLE customers (

    customer_id CHAR(32) NOT NULL,

    customer_unique_id CHAR(32) NOT NULL,

    customer_zip_code_prefix CHAR(5) NOT NULL,

    customer_city VARCHAR(150) NOT NULL,

    customer_state CHAR(2) NOT NULL,

    PRIMARY KEY (customer_id),

    INDEX idx_customer_unique_id (customer_unique_id)

) ENGINE = InnoDB
DEFAULT CHARSET = utf8mb4
COLLATE = utf8mb4_0900_ai_ci;

DESCRIBE customers;

-- Table 3: Sellers

CREATE TABLE sellers (

    seller_id CHAR(32) NOT NULL,

    seller_zip_code_prefix CHAR(5) NOT NULL,

    seller_city VARCHAR(150) NOT NULL,

    seller_state CHAR(2) NOT NULL,

    PRIMARY KEY (seller_id)

) ENGINE = InnoDB
DEFAULT CHARSET = utf8mb4
COLLATE = utf8mb4_0900_ai_ci;

DESCRIBE sellers;

SELECT COUNT(*) AS total_records
FROM sellers;

-- Table 4: Products

CREATE TABLE products (

    product_id CHAR(32) NOT NULL,

    product_category_name VARCHAR(255) NOT NULL,

    product_name_length INT NULL,

    product_description_length INT NULL,

    product_photos_qty INT NULL,

    product_weight_g INT NULL,

    product_length_cm INT NULL,

    product_height_cm INT NULL,

    product_width_cm INT NULL,

    PRIMARY KEY (product_id),

    CONSTRAINT fk_products_category
        FOREIGN KEY (product_category_name)
        REFERENCES category_translation
        (product_category_name)

) ENGINE = InnoDB
DEFAULT CHARSET = utf8mb4
COLLATE = utf8mb4_0900_ai_ci;

DESCRIBE products;

SHOW CREATE TABLE products;

SELECT COUNT(*) AS total_records
FROM products;

-- Table 5: Orders

CREATE TABLE orders (

    order_id CHAR(32) NOT NULL,

    customer_id CHAR(32) NOT NULL,

    order_status VARCHAR(50) NOT NULL,

    order_purchase_timestamp DATETIME NOT NULL,

    order_approved_at DATETIME NULL,

    order_delivered_carrier_date DATETIME NULL,

    order_delivered_customer_date DATETIME NULL,

    order_estimated_delivery_date DATETIME NOT NULL,

    date_quality_flag VARCHAR(50) NOT NULL,

    PRIMARY KEY (order_id),

    CONSTRAINT fk_orders_customer
        FOREIGN KEY (customer_id)
        REFERENCES customers (customer_id)

) ENGINE = InnoDB
DEFAULT CHARSET = utf8mb4
COLLATE = utf8mb4_0900_ai_ci;

DESCRIBE orders;

SHOW CREATE TABLE orders;

SELECT COUNT(*) AS total_records
FROM orders;

-- Table 6: Order Items

CREATE TABLE order_items (

    order_id CHAR(32) NOT NULL,

    order_item_id INT NOT NULL,

    product_id CHAR(32) NOT NULL,

    seller_id CHAR(32) NOT NULL,

    shipping_limit_date DATETIME NOT NULL,

    price DECIMAL(12,2) NOT NULL,

    freight_value DECIMAL(12,2) NOT NULL,

    PRIMARY KEY (order_id, order_item_id),

    CONSTRAINT fk_items_order
        FOREIGN KEY (order_id)
        REFERENCES orders (order_id),

    CONSTRAINT fk_items_product
        FOREIGN KEY (product_id)
        REFERENCES products (product_id),

    CONSTRAINT fk_items_seller
        FOREIGN KEY (seller_id)
        REFERENCES sellers (seller_id)

) ENGINE = InnoDB
DEFAULT CHARSET = utf8mb4
COLLATE = utf8mb4_0900_ai_ci;

DESCRIBE order_items;

SHOW CREATE TABLE order_items;

SELECT COUNT(*) AS total_records
FROM order_items;

-- Table 7: Order Payments

CREATE TABLE order_payments (

    order_id CHAR(32) NOT NULL,

    payment_sequential INT NOT NULL,

    payment_type VARCHAR(50) NOT NULL,

    payment_installments INT NOT NULL,

    payment_value DECIMAL(12,2) NOT NULL,

    PRIMARY KEY (order_id, payment_sequential),

    CONSTRAINT fk_payments_order
        FOREIGN KEY (order_id)
        REFERENCES orders (order_id)

) ENGINE = InnoDB
DEFAULT CHARSET = utf8mb4
COLLATE = utf8mb4_0900_ai_ci;

DESCRIBE order_payments;

SHOW CREATE TABLE order_payments;

SELECT COUNT(*) AS total_records
FROM order_payments;

-- Table 8: Order Reviews

CREATE TABLE order_reviews (

    review_row_id BIGINT UNSIGNED AUTO_INCREMENT,

    review_id CHAR(32) NOT NULL,

    order_id CHAR(32) NOT NULL,

    review_score TINYINT NOT NULL,

    review_comment_title TEXT NULL,

    review_comment_message TEXT NULL,

    review_creation_date DATETIME NOT NULL,

    review_answer_timestamp DATETIME NOT NULL,

    PRIMARY KEY (review_row_id),

    INDEX idx_review_id (review_id),

    CONSTRAINT fk_reviews_order
        FOREIGN KEY (order_id)
        REFERENCES orders (order_id)

) ENGINE = InnoDB
DEFAULT CHARSET = utf8mb4
COLLATE = utf8mb4_0900_ai_ci;

DESCRIBE order_reviews;

SHOW CREATE TABLE order_reviews;

SELECT COUNT(*) AS total_records
FROM order_reviews;

-- Table 9: Geolocation

CREATE TABLE geolocation (

    geolocation_id BIGINT UNSIGNED AUTO_INCREMENT,

    geolocation_zip_code_prefix CHAR(5) NOT NULL,

    geolocation_lat DOUBLE NOT NULL,

    geolocation_lng DOUBLE NOT NULL,

    geolocation_city VARCHAR(150) NOT NULL,

    geolocation_state CHAR(2) NOT NULL,

    PRIMARY KEY (geolocation_id),

    INDEX idx_geolocation_zip
        (geolocation_zip_code_prefix)

) ENGINE = InnoDB
DEFAULT CHARSET = utf8mb4
COLLATE = utf8mb4_0900_ai_ci;

DESCRIBE geolocation;

SHOW CREATE TABLE geolocation;

SELECT COUNT(*) AS total_records
FROM geolocation;

SHOW TABLES;
