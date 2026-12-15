USE ecommerce_analytics_model;

SELECT
	p.product_category_name_english AS category,
    ROUND(SUM(s.price),2) AS total_gmv,
    COUNT(DISTINCT s.order_id) AS total_orders,
    SUM(s.item_quantity) AS items_sold,
    COUNT(DISTINCT s.product_id) AS unique_products,
    ROUND(AVG(s.price),2) AS average_item_price
FROM fact_sales s
INNER JOIN dim_product p
			ON s.product_id = p.product_id
WHERE s.order_status = 'delivered'
GROUP BY p.product_category_name_english
ORDER BY total_gmv DESC;        

-- Top 10 products by sales value

SELECT
    s.product_id,
    p.product_category_name_english AS category,
    ROUND(SUM(s.price), 2) AS total_gmv,
    SUM(s.item_quantity) AS items_sold,
    COUNT(DISTINCT s.order_id) AS total_orders

FROM fact_sales s

INNER JOIN dim_product p
    ON s.product_id = p.product_id

WHERE s.order_status = 'delivered'

GROUP BY
    s.product_id,
    p.product_category_name_english

ORDER BY total_gmv DESC, s.product_id

LIMIT 10;   

-- Category sales contribution
WITH category_sales AS (
	SELECT
		p.product_category_name_english AS category,
        SUM(s.price) AS total_gmv,
        SUM(s.item_quantity) AS items_sold
FROM fact_sales s 
INNER JOIN dim_product p 
	ON s.product_id = p.product_id
WHERE s.order_status = 'delivered'
GROUP BY p.product_category_name_english
)
SELECT 
	category,
    ROUND(total_gmv,2) AS total_gmv,
    items_sold,
	DENSE_RANK() OVER(
		ORDER BY total_gmv DESC
	) AS sales_rank,
ROUND(
	total_gmv *100.0/
    NULLIF(SUM(total_gmv) OVER (),0),
    2
    ) AS sales_contribution_percentage
FROM category_sales
ORDER BY sales_rank,category;

-- product ranking with each category
WITH product_sales AS (
	SELECT
		s.product_id,
        p.product_category_name_english AS category,
        SUM(s.price) AS total_gmv,
        SUM(s.item_quantity) AS items_sold
FROM fact_sales s 
INNER JOIN dim_product p 
	ON s.product_id = p.product_id
WHERE s.order_status = 'delivered'
GROUP BY 
	s.product_id,
    p.product_category_name_english
),
ranked_products AS (
	SELECT
		*,
        ROW_NUMBER() OVER(
			PARTITION BY category
            ORDER BY total_gmv DESC, product_id
		) AS product_rank
    FROM product_sales
)
SELECT
	category,
    product_id,
    ROUND(total_gmv,2) AS total_gmv,
    items_sold,
    product_rank
FROM ranked_products
WHERE product_rank <=3
ORDER BY category, product_rank;    

-- Products with low observed demand
SELECT
	p.product_id,
    p.product_category_name_english AS category,
    COALESCE(
		SUM(s.item_quantity),0
     )AS items_sold,
     ROUND( 
		COALESCE(SUM(s.price),0),2
	) AS total_gmv,
    COUNT(DISTINCT s.order_id) AS total_orders
FROM  dim_product p
LEFT JOIN fact_sales s
	ON p.product_id = s.product_id
    AND s.order_status = 'delivered'
GROUP BY
	p.product_id,
    p.product_category_name_english
HAVING items_sold <=2
ORDER BY items_sold, total_gmv, p.product_id;    
 
 -- ABC product classification

WITH product_sales AS (
    SELECT
        product_id,
        SUM(price) AS total_gmv,
        SUM(item_quantity) AS items_sold

    FROM fact_sales

    WHERE order_status = 'delivered'

    GROUP BY product_id
),

cumulative_sales AS (
    SELECT
        *,

        SUM(total_gmv) OVER (
            ORDER BY total_gmv DESC, product_id
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND CURRENT ROW
        ) AS cumulative_gmv,

        SUM(total_gmv) OVER () AS overall_gmv

    FROM product_sales
),

abc_classification AS (
    SELECT
        *,

        CASE
            WHEN (cumulative_gmv - total_gmv)
                 / NULLIF(overall_gmv, 0) < 0.80
                THEN 'A'

            WHEN (cumulative_gmv - total_gmv)
                 / NULLIF(overall_gmv, 0) < 0.95
                THEN 'B'

            ELSE 'C'
        END AS abc_class

    FROM cumulative_sales
)

SELECT
    abc_class,
    COUNT(*) AS total_products,
    ROUND(SUM(total_gmv), 2) AS total_gmv,
    SUM(items_sold) AS items_sold,

    ROUND(
        SUM(total_gmv) * 100.0 /
        NULLIF(MAX(overall_gmv), 0),
        2
    ) AS sales_contribution_percentage

FROM abc_classification

GROUP BY abc_class

ORDER BY abc_class;

-- Category sales integrity validation

WITH category_total AS (
    SELECT SUM(s.price) AS category_gmv

    FROM fact_sales s

    INNER JOIN dim_product p
        ON s.product_id = p.product_id

    WHERE s.order_status = 'delivered'
),

overall_total AS (
    SELECT SUM(price) AS overall_gmv
    FROM fact_sales
    WHERE order_status = 'delivered'
)

SELECT
    category_gmv,
    overall_gmv,

    ROUND(
        category_gmv - overall_gmv, 2
    ) AS difference,

    CASE
        WHEN category_gmv = overall_gmv
            THEN 'Passed'
        ELSE 'Failed'
    END AS validation_status

FROM category_total
CROSS JOIN overall_total;