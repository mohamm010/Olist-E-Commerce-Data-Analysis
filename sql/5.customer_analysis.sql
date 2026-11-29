
-- =====================================================
-- CUSTOMER ANALYSIS
-- =====================================================

-- 01. Customer Order Frequency Distribution
WITH customer_order_counts AS (
    SELECT
        c.customer_unique_id,
        COUNT(o.order_id) AS total_orders
    FROM customers AS c
    LEFT JOIN orders AS o
        ON c.customer_id = o.customer_id
    WHERE c.customer_unique_id IS NOT NULL
    GROUP BY c.customer_unique_id
)
SELECT
    total_orders,
    COUNT(*) AS total_customers,
    ROUND(
        COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (),
        2
    ) AS customer_percentage
FROM customer_order_counts
GROUP BY total_orders
ORDER BY total_orders;


-- 02. Customer Segmentation by Purchase Frequency
WITH customer_order_counts AS (
    SELECT
        c.customer_unique_id,
        COUNT(o.order_id) AS total_orders
    FROM customers AS c
    LEFT JOIN orders AS o
        ON c.customer_id = o.customer_id
    WHERE c.customer_unique_id IS NOT NULL
    GROUP BY c.customer_unique_id
),
customer_segments AS (
    SELECT
        customer_unique_id,
        total_orders,
        CASE
            WHEN total_orders = 1 THEN 'One-Time Customer'
            WHEN total_orders BETWEEN 2 AND 3 THEN 'Repeat Customer'
            WHEN total_orders >= 4 THEN 'Frequent Customer'
            ELSE 'No Orders'
        END AS customer_segment
    FROM customer_order_counts
)
SELECT
    customer_segment,
    COUNT(*) AS total_customers,
    ROUND(
        COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (),
        2
    ) AS customer_percentage,
    ROUND(AVG(total_orders), 2) AS average_orders_per_customer
FROM customer_segments
GROUP BY customer_segment
ORDER BY
    CASE customer_segment
        WHEN 'Frequent Customer' THEN 1
        WHEN 'Repeat Customer' THEN 2
        WHEN 'One-Time Customer' THEN 3
        ELSE 4
    END;


-- 03. Repeat Customer Rate
WITH customer_order_counts AS (
    SELECT
        c.customer_unique_id,
        COUNT(o.order_id) AS total_orders
    FROM customers AS c
    INNER JOIN orders AS o
        ON c.customer_id = o.customer_id
    WHERE c.customer_unique_id IS NOT NULL
    GROUP BY c.customer_unique_id
)
SELECT
    COUNT(*) AS total_customers,
    COUNT(*) FILTER (
        WHERE total_orders > 1
    ) AS repeat_customers,
    COUNT(*) FILTER (
        WHERE total_orders = 1
    ) AS one_time_customers,
    ROUND(
        COUNT(*) FILTER (
            WHERE total_orders > 1
        ) * 100.0 / NULLIF(COUNT(*), 0),
        2
    ) AS repeat_customer_rate
FROM customer_order_counts;


-- 04. Top 10 Customers by Order Volume
WITH customer_order_counts AS (
    SELECT
        c.customer_unique_id,
        COUNT(o.order_id) AS total_orders
    FROM customers AS c
    INNER JOIN orders AS o
        ON c.customer_id = o.customer_id
    WHERE c.customer_unique_id IS NOT NULL
    GROUP BY c.customer_unique_id
),
ranked_customers AS (
    SELECT
        customer_unique_id,
        total_orders,
        DENSE_RANK() OVER (
            ORDER BY total_orders DESC
        ) AS customer_rank
    FROM customer_order_counts
)
SELECT
    customer_unique_id,
    total_orders,
    customer_rank
FROM ranked_customers
WHERE customer_rank <= 10
ORDER BY customer_rank, customer_unique_id;


-- 05. Top 10 Customers by Historical Payment Value
WITH order_payment_totals AS (
    SELECT
        order_id,
        SUM(payment_value) AS total_payment_value
    FROM order_payments
    GROUP BY order_id
),
customer_payment_totals AS (
    SELECT
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS total_orders,
        SUM(opt.total_payment_value) AS total_customer_payment_value
    FROM orders AS o
    INNER JOIN customers AS c
        ON o.customer_id = c.customer_id
    INNER JOIN order_payment_totals AS opt
        ON o.order_id = opt.order_id
    WHERE c.customer_unique_id IS NOT NULL
    GROUP BY c.customer_unique_id
),
ranked_customers AS (
    SELECT
        customer_unique_id,
        total_orders,
        total_customer_payment_value,
        DENSE_RANK() OVER (
            ORDER BY total_customer_payment_value DESC
        ) AS payment_rank
    FROM customer_payment_totals
)
SELECT
    customer_unique_id,
    total_orders,
    ROUND(total_customer_payment_value, 2)
        AS total_customer_payment_value,
    payment_rank
FROM ranked_customers
WHERE payment_rank <= 10
ORDER BY payment_rank, customer_unique_id;


-- 06. Average Time Between Purchases
WITH customer_purchase_intervals AS (
    SELECT
        c.customer_unique_id,
        o.order_purchase_timestamp,
        LAG(o.order_purchase_timestamp) OVER (
            PARTITION BY c.customer_unique_id
            ORDER BY o.order_purchase_timestamp, o.order_id
        ) AS previous_purchase_timestamp
    FROM orders AS o
    INNER JOIN customers AS c
        ON o.customer_id = c.customer_id
    WHERE c.customer_unique_id IS NOT NULL
      AND o.order_purchase_timestamp IS NOT NULL
),
purchase_intervals AS (
    SELECT
        customer_unique_id,
        EXTRACT(
            EPOCH FROM (
                order_purchase_timestamp
                - previous_purchase_timestamp
            )
        ) / 86400.0 AS days_between_purchases
    FROM customer_purchase_intervals
    WHERE previous_purchase_timestamp IS NOT NULL
)
SELECT
    COUNT(*) AS total_purchase_intervals,
    COUNT(DISTINCT customer_unique_id) AS repeat_customers,
    ROUND(AVG(days_between_purchases)::NUMERIC, 2)
        AS average_days_between_purchases,
    ROUND(MIN(days_between_purchases)::NUMERIC, 2)
        AS minimum_days_between_purchases,
    ROUND(MAX(days_between_purchases)::NUMERIC, 2)
        AS maximum_days_between_purchases
FROM purchase_intervals;


-- 07. Monthly New vs. Returning Customers
WITH customer_first_purchase AS (
    SELECT
        c.customer_unique_id,
        MIN(o.order_purchase_timestamp) AS first_purchase_timestamp
    FROM orders AS o
    INNER JOIN customers AS c
        ON o.customer_id = c.customer_id
    WHERE c.customer_unique_id IS NOT NULL
      AND o.order_purchase_timestamp IS NOT NULL
    GROUP BY c.customer_unique_id
),
monthly_customer_activity AS (
    SELECT DISTINCT
        c.customer_unique_id,
        DATE_TRUNC('month', o.order_purchase_timestamp) AS month
    FROM orders AS o
    INNER JOIN customers AS c
        ON o.customer_id = c.customer_id
    WHERE c.customer_unique_id IS NOT NULL
      AND o.order_purchase_timestamp IS NOT NULL
),
customer_classification AS (
    SELECT
        mca.month,
        mca.customer_unique_id,
        CASE
            WHEN DATE_TRUNC('month', cfp.first_purchase_timestamp)
                 = mca.month
                THEN 'New Customers'
            ELSE 'Returning Customers'
        END AS customer_type
    FROM monthly_customer_activity AS mca
    INNER JOIN customer_first_purchase AS cfp
        ON mca.customer_unique_id = cfp.customer_unique_id
)
SELECT
    month,
    COUNT(*) FILTER (
        WHERE customer_type = 'New Customers'
    ) AS new_customers,
    COUNT(*) FILTER (
        WHERE customer_type = 'Returning Customers'
    ) AS returning_customers,
    COUNT(*) AS total_active_customers
FROM customer_classification
GROUP BY month
ORDER BY month;
