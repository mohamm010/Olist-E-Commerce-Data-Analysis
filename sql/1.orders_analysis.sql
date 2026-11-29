
-- =====================================================
-- ORDERS ANALYSIS
-- =====================================================

-- 01. Order Status Distribution
SELECT
    order_status,
    COUNT(*) AS total_orders
FROM orders
GROUP BY order_status
ORDER BY total_orders DESC;


-- 02. Order Status Percentage
SELECT
    order_status,
    COUNT(*) AS total_orders,
    ROUND(
        COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (),
        2
    ) AS percentage
FROM orders
GROUP BY order_status
ORDER BY total_orders DESC;


-- 03. Monthly Orders Trend
SELECT
    DATE_TRUNC('month', order_purchase_timestamp) AS month,
    COUNT(*) AS total_orders
FROM orders
WHERE order_purchase_timestamp IS NOT NULL
GROUP BY 1
ORDER BY 1;


-- 04. Monthly Order Status Distribution
SELECT
    DATE_TRUNC('month', order_purchase_timestamp) AS month,
    order_status,
    COUNT(*) AS total_orders,
    ROUND(
        COUNT(*) * 100.0
        / SUM(COUNT(*)) OVER (
            PARTITION BY DATE_TRUNC('month', order_purchase_timestamp)
        ),
        2
    ) AS monthly_percentage
FROM orders
WHERE order_purchase_timestamp IS NOT NULL
GROUP BY 1, 2
ORDER BY 1, 2;


-- 05. Month-over-Month Order Growth
WITH date_bounds AS (
    SELECT
        DATE_TRUNC('month', MIN(order_purchase_timestamp)) AS first_month,
        DATE_TRUNC('month', MAX(order_purchase_timestamp)) AS last_month
    FROM orders
    WHERE order_purchase_timestamp IS NOT NULL
),
calendar_months AS (
    SELECT
        GENERATE_SERIES(
            first_month,
            last_month,
            INTERVAL '1 month'
        ) AS month
    FROM date_bounds
),
monthly_orders AS (
    SELECT
        DATE_TRUNC('month', order_purchase_timestamp) AS month,
        COUNT(*) AS total_orders
    FROM orders
    WHERE order_purchase_timestamp IS NOT NULL
    GROUP BY 1
),
monthly_comparison AS (
    SELECT
        cm.month,
        COALESCE(mo.total_orders, 0) AS total_orders,
        LAG(COALESCE(mo.total_orders, 0)) OVER (
            ORDER BY cm.month
        ) AS previous_month_orders
    FROM calendar_months AS cm
    LEFT JOIN monthly_orders AS mo
        ON cm.month = mo.month
)
SELECT
    month,
    total_orders,
    previous_month_orders,
    total_orders - previous_month_orders AS order_difference,
    ROUND(
        (total_orders - previous_month_orders) * 100.0
        / NULLIF(previous_month_orders, 0),
        2
    ) AS growth_percentage
FROM monthly_comparison
ORDER BY month;


-- 06. Cumulative Monthly Orders
WITH monthly_orders AS (
    SELECT
        DATE_TRUNC('month', order_purchase_timestamp) AS month,
        COUNT(*) AS total_orders
    FROM orders
    WHERE order_purchase_timestamp IS NOT NULL
    GROUP BY 1
)
SELECT
    month,
    total_orders,
    SUM(total_orders) OVER (
        ORDER BY month
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS cumulative_orders
FROM monthly_orders
ORDER BY month;


-- 07. Orders by Customer State
SELECT
    c.customer_state,
    COUNT(o.order_id) AS total_orders,
    RANK() OVER (
        ORDER BY COUNT(o.order_id) DESC
    ) AS state_rank,
    ROUND(
        COUNT(o.order_id) * 100.0
        / SUM(COUNT(o.order_id)) OVER (),
        2
    ) AS order_percentage
FROM orders AS o
INNER JOIN customers AS c
    ON o.customer_id = c.customer_id
GROUP BY c.customer_state
ORDER BY total_orders DESC;
