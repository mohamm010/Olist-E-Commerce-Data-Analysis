
-- =====================================================
-- SALES & PAYMENTS ANALYSIS
-- =====================================================

-- 01. Total Payment Value
SELECT
    ROUND(SUM(payment_value), 2) AS total_payment_value
FROM order_payments;


-- 02. Average Order Value
SELECT
    ROUND(
        SUM(payment_value)
        / NULLIF(COUNT(DISTINCT order_id), 0),
        2
    ) AS average_order_value
FROM order_payments;


-- 03. Payment Method Performance
SELECT
    payment_type,
    COUNT(*) AS payment_records,
    COUNT(DISTINCT order_id) AS total_orders,
    ROUND(SUM(payment_value), 2) AS total_payment_value,
    ROUND(
        SUM(payment_value) * 100.0
        / NULLIF(SUM(SUM(payment_value)) OVER (), 0),
        2
    ) AS payment_value_percentage
FROM order_payments
GROUP BY payment_type
ORDER BY total_payment_value DESC;


-- 04. Payment Installment Analysis
SELECT
    payment_installments,
    COUNT(*) AS payment_records,
    COUNT(DISTINCT order_id) AS total_orders,
    ROUND(AVG(payment_value), 2) AS average_payment_value,
    ROUND(SUM(payment_value), 2) AS total_payment_value
FROM order_payments
GROUP BY payment_installments
ORDER BY payment_installments;


-- 05. Monthly Payment Trend
SELECT
    DATE_TRUNC('month', o.order_purchase_timestamp) AS month,
    COUNT(DISTINCT o.order_id) AS total_orders,
    ROUND(SUM(p.payment_value), 2) AS total_payment_value,
    ROUND(
        SUM(p.payment_value)
        / NULLIF(COUNT(DISTINCT o.order_id), 0),
        2
    ) AS average_order_value
FROM orders AS o
INNER JOIN order_payments AS p
    ON o.order_id = p.order_id
WHERE o.order_purchase_timestamp IS NOT NULL
GROUP BY 1
ORDER BY 1;


-- 06. Month-over-Month Payment Growth
WITH monthly_payments AS (
    SELECT
        DATE_TRUNC('month', o.order_purchase_timestamp) AS month,
        SUM(p.payment_value) AS total_payment_value
    FROM orders AS o
    INNER JOIN order_payments AS p
        ON o.order_id = p.order_id
    WHERE o.order_purchase_timestamp IS NOT NULL
    GROUP BY 1
),
date_bounds AS (
    SELECT
        MIN(month) AS first_month,
        MAX(month) AS last_month
    FROM monthly_payments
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
monthly_comparison AS (
    SELECT
        cm.month,
        COALESCE(mp.total_payment_value, 0) AS total_payment_value,
        LAG(COALESCE(mp.total_payment_value, 0)) OVER (
            ORDER BY cm.month
        ) AS previous_month_payment_value
    FROM calendar_months AS cm
    LEFT JOIN monthly_payments AS mp
        ON cm.month = mp.month
)
SELECT
    month,
    ROUND(total_payment_value, 2) AS total_payment_value,
    ROUND(previous_month_payment_value, 2) AS previous_month_payment_value,
    ROUND(
        total_payment_value - previous_month_payment_value,
        2
    ) AS payment_value_difference,
    ROUND(
        (total_payment_value - previous_month_payment_value) * 100.0
        / NULLIF(previous_month_payment_value, 0),
        2
    ) AS growth_percentage
FROM monthly_comparison
ORDER BY month;


-- 07. Cumulative Monthly Payment Value
WITH monthly_payments AS (
    SELECT
        DATE_TRUNC('month', o.order_purchase_timestamp) AS month,
        SUM(p.payment_value) AS total_payment_value
    FROM orders AS o
    INNER JOIN order_payments AS p
        ON o.order_id = p.order_id
    WHERE o.order_purchase_timestamp IS NOT NULL
    GROUP BY 1
)
SELECT
    month,
    ROUND(total_payment_value, 2) AS total_payment_value,
    ROUND(
        SUM(total_payment_value) OVER (
            ORDER BY month
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ),
        2
    ) AS cumulative_payment_value
FROM monthly_payments
ORDER BY month;


-- 08. Payment Value by Customer State
SELECT
    c.customer_state,
    COUNT(DISTINCT o.order_id) AS total_orders,
    ROUND(SUM(p.payment_value), 2) AS total_payment_value,
    ROUND(
        SUM(p.payment_value) * 100.0
        / NULLIF(SUM(SUM(p.payment_value)) OVER (), 0),
        2
    ) AS payment_value_percentage
FROM order_payments AS p
INNER JOIN orders AS o
    ON p.order_id = o.order_id
INNER JOIN customers AS c
    ON o.customer_id = c.customer_id
GROUP BY c.customer_state
ORDER BY total_payment_value DESC;


-- 09. Top 10 Orders by Payment Value
WITH order_payment_totals AS (
    SELECT
        order_id,
        SUM(payment_value) AS total_payment_value
    FROM order_payments
    GROUP BY order_id
),
ranked_orders AS (
    SELECT
        opt.order_id,
        o.order_status,
        opt.total_payment_value,
        DENSE_RANK() OVER (
            ORDER BY opt.total_payment_value DESC
        ) AS payment_rank
    FROM order_payment_totals AS opt
    INNER JOIN orders AS o
        ON opt.order_id = o.order_id
)
SELECT
    order_id,
    order_status,
    ROUND(total_payment_value, 2) AS total_payment_value,
    payment_rank
FROM ranked_orders
WHERE payment_rank <= 10
ORDER BY payment_rank, order_id;
