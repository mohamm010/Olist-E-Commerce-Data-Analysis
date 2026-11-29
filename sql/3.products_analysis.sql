
-- =====================================================
-- PRODUCTS ANALYSIS
-- =====================================================

-- 01. Product Category Performance
SELECT
    COALESCE(
        ct.product_category_name_english,
        p.product_category_name,
        'Unknown'
    ) AS product_category,
    COUNT(*) AS items_sold,
    COUNT(DISTINCT oi.order_id) AS total_orders,
    ROUND(SUM(oi.price), 2) AS total_sales,
    ROUND(AVG(oi.price), 2) AS average_item_price
FROM order_items AS oi
INNER JOIN products AS p
    ON oi.product_id = p.product_id
LEFT JOIN category_translation AS ct
    ON p.product_category_name = ct.product_category_name
GROUP BY 1
ORDER BY total_sales DESC;


-- 02. Top 10 Products by Sales Value
WITH product_sales AS (
    SELECT
        p.product_id,
        COALESCE(
            ct.product_category_name_english,
            p.product_category_name,
            'Unknown'
        ) AS product_category,
        COUNT(*) AS items_sold,
        SUM(oi.price) AS total_sales
    FROM order_items AS oi
    INNER JOIN products AS p
        ON oi.product_id = p.product_id
    LEFT JOIN category_translation AS ct
        ON p.product_category_name = ct.product_category_name
    GROUP BY p.product_id, 2
),
ranked_products AS (
    SELECT
        product_id,
        product_category,
        items_sold,
        total_sales,
        DENSE_RANK() OVER (
            ORDER BY total_sales DESC
        ) AS sales_rank
    FROM product_sales
)
SELECT
    product_id,
    product_category,
    items_sold,
    ROUND(total_sales, 2) AS total_sales,
    sales_rank
FROM ranked_products
WHERE sales_rank <= 10
ORDER BY sales_rank, product_id;


-- 03. Top 10 Products by Units Sold
WITH product_volume AS (
    SELECT
        p.product_id,
        COALESCE(
            ct.product_category_name_english,
            p.product_category_name,
            'Unknown'
        ) AS product_category,
        COUNT(*) AS units_sold,
        COUNT(DISTINCT oi.order_id) AS total_orders
    FROM order_items AS oi
    INNER JOIN products AS p
        ON oi.product_id = p.product_id
    LEFT JOIN category_translation AS ct
        ON p.product_category_name = ct.product_category_name
    GROUP BY p.product_id, 2
),
ranked_products AS (
    SELECT
        product_id,
        product_category,
        units_sold,
        total_orders,
        DENSE_RANK() OVER (
            ORDER BY units_sold DESC
        ) AS units_rank
    FROM product_volume
)
SELECT
    product_id,
    product_category,
    units_sold,
    total_orders,
    units_rank
FROM ranked_products
WHERE units_rank <= 10
ORDER BY units_rank, product_id;


-- 04. Product Category Sales Contribution
WITH category_sales AS (
    SELECT
        COALESCE(
            ct.product_category_name_english,
            p.product_category_name,
            'Unknown'
        ) AS product_category,
        SUM(oi.price) AS total_sales
    FROM order_items AS oi
    INNER JOIN products AS p
        ON oi.product_id = p.product_id
    LEFT JOIN category_translation AS ct
        ON p.product_category_name = ct.product_category_name
    GROUP BY 1
),
category_contribution AS (
    SELECT
        product_category,
        total_sales,
        SUM(total_sales) OVER () AS overall_sales,
        SUM(total_sales) OVER (
            ORDER BY total_sales DESC, product_category
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS cumulative_sales
    FROM category_sales
)
SELECT
    product_category,
    ROUND(total_sales, 2) AS total_sales,
    ROUND(
        total_sales * 100.0 / NULLIF(overall_sales, 0),
        2
    ) AS sales_percentage,
    ROUND(
        cumulative_sales * 100.0 / NULLIF(overall_sales, 0),
        2
    ) AS cumulative_sales_percentage
FROM category_contribution
ORDER BY total_sales DESC;


-- 05. Monthly Product Category Sales Trend
SELECT
    DATE_TRUNC('month', o.order_purchase_timestamp) AS month,
    COALESCE(
        ct.product_category_name_english,
        p.product_category_name,
        'Unknown'
    ) AS product_category,
    COUNT(*) AS items_sold,
    ROUND(SUM(oi.price), 2) AS total_sales
FROM orders AS o
INNER JOIN order_items AS oi
    ON o.order_id = oi.order_id
INNER JOIN products AS p
    ON oi.product_id = p.product_id
LEFT JOIN category_translation AS ct
    ON p.product_category_name = ct.product_category_name
WHERE o.order_purchase_timestamp IS NOT NULL
GROUP BY 1, 2
ORDER BY 1, total_sales DESC;


-- 06. Top 3 Product Categories by Month
WITH monthly_category_sales AS (
    SELECT
        DATE_TRUNC('month', o.order_purchase_timestamp) AS month,
        COALESCE(
            ct.product_category_name_english,
            p.product_category_name,
            'Unknown'
        ) AS product_category,
        SUM(oi.price) AS total_sales
    FROM orders AS o
    INNER JOIN order_items AS oi
        ON o.order_id = oi.order_id
    INNER JOIN products AS p
        ON oi.product_id = p.product_id
    LEFT JOIN category_translation AS ct
        ON p.product_category_name = ct.product_category_name
    WHERE o.order_purchase_timestamp IS NOT NULL
    GROUP BY 1, 2
),
ranked_categories AS (
    SELECT
        month,
        product_category,
        total_sales,
        DENSE_RANK() OVER (
            PARTITION BY month
            ORDER BY total_sales DESC
        ) AS category_rank
    FROM monthly_category_sales
)
SELECT
    month,
    product_category,
    ROUND(total_sales, 2) AS total_sales,
    category_rank
FROM ranked_categories
WHERE category_rank <= 3
ORDER BY month, category_rank, product_category;


-- 07. Freight Impact by Product Category
SELECT
    COALESCE(
        ct.product_category_name_english,
        p.product_category_name,
        'Unknown'
    ) AS product_category,
    ROUND(SUM(oi.price), 2) AS total_product_sales,
    ROUND(SUM(oi.freight_value), 2) AS total_freight,
    ROUND(
        SUM(oi.freight_value) * 100.0
        / NULLIF(SUM(oi.price), 0),
        2
    ) AS freight_to_sales_percentage
FROM order_items AS oi
INNER JOIN products AS p
    ON oi.product_id = p.product_id
LEFT JOIN category_translation AS ct
    ON p.product_category_name = ct.product_category_name
GROUP BY 1
ORDER BY freight_to_sales_percentage DESC NULLS LAST;


-- 08. Products Without Sales
SELECT
    p.product_id,
    COALESCE(
        ct.product_category_name_english,
        p.product_category_name,
        'Unknown'
    ) AS product_category
FROM products AS p
LEFT JOIN order_items AS oi
    ON p.product_id = oi.product_id
LEFT JOIN category_translation AS ct
    ON p.product_category_name = ct.product_category_name
WHERE oi.product_id IS NULL
ORDER BY product_category, p.product_id;
