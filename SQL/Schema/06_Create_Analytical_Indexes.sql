USE ecommerce_analytics_model;

CREATE INDEX idx_sales_status_date
ON fact_sales(order_status, purchase_date);

CREATE INDEX idx_orders_status_date
ON fact_orders(order_status, purchase_date);

CREATE INDEX idx_payments_type
ON fact_payments(payment_type);

CREATE INDEX idx_reviews_score
ON fact_reviews(review_score);

CREATE INDEX idx_dim_customer_unique
ON dim_customer(customer_unique_id);

CREATE INDEX idx_dim_customer_state
ON dim_customer(customer_state);

CREATE INDEX idx_dim_product_category
ON dim_product(product_category_name_english);

SELECT
    TABLE_NAME,
    COUNT(DISTINCT INDEX_NAME) AS total_indexes
FROM information_schema.STATISTICS
WHERE TABLE_SCHEMA = 'ecommerce_analytics_model'
GROUP BY TABLE_NAME
ORDER BY TABLE_NAME;