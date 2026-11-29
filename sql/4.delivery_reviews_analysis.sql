
-- =====================================================
-- DELIVERY & REVIEWS ANALYSIS
-- =====================================================

-- 01. Overall Delivery Performance
SELECT
    COUNT(*) AS delivered_orders,
    ROUND(
        AVG(
            EXTRACT(
                EPOCH FROM (
                    order_delivered_customer_date
                    - order_purchase_timestamp
                )
            ) / 86400.0
        )::NUMERIC,
        2
    ) AS average_delivery_days,
    ROUND(
        PERCENTILE_CONT(0.5) WITHIN GROUP (
            ORDER BY EXTRACT(
                EPOCH FROM (
                    order_delivered_customer_date
                    - order_purchase_timestamp
                )
            ) / 86400.0
        )::NUMERIC,
        2
    ) AS median_delivery_days
FROM orders
WHERE order_status = 'delivered'
  AND order_purchase_timestamp IS NOT NULL
  AND order_delivered_customer_date IS NOT NULL;


-- 02. Delivery Performance by Customer State
SELECT
    c.customer_state,
    COUNT(o.order_id) AS delivered_orders,
    ROUND(
        AVG(
            EXTRACT(
                EPOCH FROM (
                    o.order_delivered_customer_date
                    - o.order_purchase_timestamp
                )
            ) / 86400.0
        )::NUMERIC,
        2
    ) AS average_delivery_days
FROM orders AS o
INNER JOIN customers AS c
    ON o.customer_id = c.customer_id
WHERE o.order_status = 'delivered'
  AND o.order_purchase_timestamp IS NOT NULL
  AND o.order_delivered_customer_date IS NOT NULL
GROUP BY c.customer_state
ORDER BY average_delivery_days;


-- 03. On-Time Delivery Performance
SELECT
    COUNT(*) AS delivered_orders,
    COUNT(*) FILTER (
        WHERE order_delivered_customer_date::DATE
              <= order_estimated_delivery_date::DATE
    ) AS on_time_orders,
    COUNT(*) FILTER (
        WHERE order_delivered_customer_date::DATE
              > order_estimated_delivery_date::DATE
    ) AS late_orders,
    ROUND(
        COUNT(*) FILTER (
            WHERE order_delivered_customer_date::DATE
                  <= order_estimated_delivery_date::DATE
        ) * 100.0 / COUNT(*),
        2
    ) AS on_time_delivery_percentage
FROM orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NOT NULL
  AND order_estimated_delivery_date IS NOT NULL;


-- 04. Monthly Delivery Performance Trend
SELECT
    DATE_TRUNC('month', order_purchase_timestamp) AS month,
    COUNT(*) AS delivered_orders,
    ROUND(
        AVG(
            EXTRACT(
                EPOCH FROM (
                    order_delivered_customer_date
                    - order_purchase_timestamp
                )
            ) / 86400.0
        )::NUMERIC,
        2
    ) AS average_delivery_days,
    ROUND(
        AVG(
            order_delivered_customer_date::DATE
            - order_estimated_delivery_date::DATE
        )::NUMERIC,
        2
    ) AS average_delivery_delay_days
FROM orders
WHERE order_status = 'delivered'
  AND order_purchase_timestamp IS NOT NULL
  AND order_delivered_customer_date IS NOT NULL
  AND order_estimated_delivery_date IS NOT NULL
GROUP BY 1
ORDER BY 1;


-- 05. Delivery Delay Distribution
WITH delivery_delays AS (
    SELECT
        order_id,
        order_delivered_customer_date::DATE
        - order_estimated_delivery_date::DATE AS delay_days
    FROM orders
    WHERE order_status = 'delivered'
      AND order_delivered_customer_date IS NOT NULL
      AND order_estimated_delivery_date IS NOT NULL
),
delay_categories AS (
    SELECT
        CASE
            WHEN delay_days < 0 THEN 'Early Delivery'
            WHEN delay_days = 0 THEN 'On-Time Delivery'
            WHEN delay_days BETWEEN 1 AND 3 THEN '1-3 Days Late'
            WHEN delay_days BETWEEN 4 AND 7 THEN '4-7 Days Late'
            ELSE 'More Than 7 Days Late'
        END AS delivery_category
    FROM delivery_delays
)
SELECT
    delivery_category,
    COUNT(*) AS total_orders,
    ROUND(
        COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (),
        2
    ) AS percentage
FROM delay_categories
GROUP BY delivery_category
ORDER BY
    CASE delivery_category
        WHEN 'Early Delivery' THEN 1
        WHEN 'On-Time Delivery' THEN 2
        WHEN '1-3 Days Late' THEN 3
        WHEN '4-7 Days Late' THEN 4
        WHEN 'More Than 7 Days Late' THEN 5
    END;


-- 06. Review Score Distribution
SELECT
    review_score,
    COUNT(*) AS total_reviews,
    ROUND(
        COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (),
        2
    ) AS review_percentage
FROM order_reviews
WHERE review_score IS NOT NULL
GROUP BY review_score
ORDER BY review_score;


-- 07. Review Scores by Delivery Performance
WITH order_review_scores AS (
    SELECT
        order_id,
        AVG(review_score) AS average_review_score
    FROM order_reviews
    WHERE review_score IS NOT NULL
    GROUP BY order_id
),
delivery_reviews AS (
    SELECT
        o.order_id,
        CASE
            WHEN o.order_delivered_customer_date::DATE
                 <= o.order_estimated_delivery_date::DATE
                THEN 'On-Time'
            ELSE 'Late'
        END AS delivery_performance,
        r.average_review_score
    FROM orders AS o
    INNER JOIN order_review_scores AS r
        ON o.order_id = r.order_id
    WHERE o.order_status = 'delivered'
      AND o.order_delivered_customer_date IS NOT NULL
      AND o.order_estimated_delivery_date IS NOT NULL
)
SELECT
    delivery_performance,
    COUNT(*) AS total_orders,
    ROUND(AVG(average_review_score), 2) AS average_review_score
FROM delivery_reviews
GROUP BY delivery_performance
ORDER BY average_review_score DESC;


-- 08. Delivery Delay and Customer Satisfaction Correlation
WITH order_review_scores AS (
    SELECT
        order_id,
        AVG(review_score) AS average_review_score
    FROM order_reviews
    WHERE review_score IS NOT NULL
    GROUP BY order_id
),
delivery_review_data AS (
    SELECT
        o.order_id,
        (
            o.order_delivered_customer_date::DATE
            - o.order_estimated_delivery_date::DATE
        )::DOUBLE PRECISION AS delay_days,
        r.average_review_score::DOUBLE PRECISION
            AS average_review_score
    FROM orders AS o
    INNER JOIN order_review_scores AS r
        ON o.order_id = r.order_id
    WHERE o.order_status = 'delivered'
      AND o.order_delivered_customer_date IS NOT NULL
      AND o.order_estimated_delivery_date IS NOT NULL
)
SELECT
    COUNT(*) AS analyzed_orders,
    ROUND(
        CORR(delay_days, average_review_score)::NUMERIC,
        4
    ) AS delay_review_correlation
FROM delivery_review_data;
