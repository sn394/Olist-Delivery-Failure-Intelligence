
-- ============================================================
-- OLIST E-COMMERCE DELIVERY FAILURE INTELLIGENCE
-- SQL ANALYSIS: H1 TO H10
-- Database: ecommerce_intelligence
-- Tool: MySQL Workbench
-- ============================================================

USE ecommerce_intelligence;


-- H1: TOTAL ELIGIBLE DELIVERED ORDERS
-- Reconstructed from the previously validated metric definition

SELECT
    COUNT(DISTINCT order_id) AS eligible_delivered_orders
FROM orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NOT NULL
  AND order_estimated_delivery_date IS NOT NULL;


-- H2: LATE VS ON-TIME DELIVERY
-- Reconstructed from the previously validated metric definition

SELECT
    CASE
        WHEN order_delivered_customer_date >
             order_estimated_delivery_date
        THEN 'Late'
        ELSE 'On-Time'
    END AS delivery_status,
    COUNT(DISTINCT order_id) AS total_orders
FROM orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NOT NULL
  AND order_estimated_delivery_date IS NOT NULL
GROUP BY delivery_status;


-- H3: DELAY SEVERITY ANALYSIS
-- Recovered query

SELECT
    CASE
        WHEN DATEDIFF(order_delivered_customer_date,
                      order_estimated_delivery_date)
             BETWEEN 1 AND 3 THEN '1-3 Days'
        WHEN DATEDIFF(order_delivered_customer_date,
                      order_estimated_delivery_date)
             BETWEEN 4 AND 7 THEN '4-7 Days'
        WHEN DATEDIFF(order_delivered_customer_date,
                      order_estimated_delivery_date)
             BETWEEN 8 AND 14 THEN '8-14 Days'
        ELSE '15+ Days'
    END AS delay_category,
    COUNT(*) AS order_count
FROM orders
WHERE order_delivered_customer_date >
      order_estimated_delivery_date
GROUP BY delay_category
ORDER BY order_count DESC;


-- H4: MONTHLY DELIVERY TREND
-- Recovered query

SELECT
    DATE_FORMAT(order_purchase_timestamp, '%Y-%m') AS order_month,
    COUNT(*) AS total_orders,
    SUM(
        CASE
            WHEN order_delivered_customer_date >
                 order_estimated_delivery_date
            THEN 1 ELSE 0
        END
    ) AS late_orders,
    ROUND(
        100.0 * SUM(
            CASE
                WHEN order_delivered_customer_date >
                     order_estimated_delivery_date
                THEN 1 ELSE 0
            END
        ) / COUNT(*), 2
    ) AS late_rate
FROM orders
WHERE order_delivered_customer_date IS NOT NULL
  AND order_estimated_delivery_date IS NOT NULL
GROUP BY order_month
ORDER BY order_month;


-- H5: CUSTOMER REVIEW SCORE BY DELIVERY STATUS
-- Reconstructed analysis

SELECT
    CASE
        WHEN o.order_delivered_customer_date >
             o.order_estimated_delivery_date
        THEN 'Late'
        ELSE 'On-Time'
    END AS delivery_status,
    COUNT(DISTINCT o.order_id) AS reviewed_orders,
    ROUND(AVG(r.review_score), 2) AS average_review_score
FROM orders o
JOIN reviews_new r
    ON o.order_id = r.order_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
  AND o.order_estimated_delivery_date IS NOT NULL
GROUP BY delivery_status;


-- H6: STATE-WISE LATE DELIVERY RATE
-- Reconstructed analysis

SELECT
    c.customer_state,
    COUNT(DISTINCT o.order_id) AS eligible_orders,
    COUNT(DISTINCT CASE
        WHEN o.order_delivered_customer_date >
             o.order_estimated_delivery_date
        THEN o.order_id
    END) AS late_orders,
    ROUND(
        100.0 * COUNT(DISTINCT CASE
            WHEN o.order_delivered_customer_date >
                 o.order_estimated_delivery_date
            THEN o.order_id
        END) / COUNT(DISTINCT o.order_id),
        2
    ) AS late_delivery_rate_pct
FROM orders o
JOIN customers c
    ON o.customer_id = c.customer_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
  AND o.order_estimated_delivery_date IS NOT NULL
GROUP BY c.customer_state
ORDER BY late_delivery_rate_pct DESC;


-- H7: REVIEW SCORE BY DELAY SEVERITY
-- Reconstructed analysis

SELECT
    CASE
        WHEN DATEDIFF(o.order_delivered_customer_date,
                      o.order_estimated_delivery_date)
             BETWEEN 1 AND 3 THEN '1-3 Days'
        WHEN DATEDIFF(o.order_delivered_customer_date,
                      o.order_estimated_delivery_date)
             BETWEEN 4 AND 7 THEN '4-7 Days'
        WHEN DATEDIFF(o.order_delivered_customer_date,
                      o.order_estimated_delivery_date)
             BETWEEN 8 AND 14 THEN '8-14 Days'
        ELSE '15+ Days'
    END AS delay_severity,
    COUNT(DISTINCT o.order_id) AS reviewed_orders,
    ROUND(AVG(r.review_score), 2) AS average_review_score
FROM orders o
JOIN reviews_new r
    ON o.order_id = r.order_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date >
      o.order_estimated_delivery_date
  AND o.order_estimated_delivery_date IS NOT NULL
GROUP BY delay_severity
ORDER BY MIN(
    DATEDIFF(o.order_delivered_customer_date,
             o.order_estimated_delivery_date)
);


-- H8: SELLER HANDOVER DELAY ANALYSIS
-- Recovered query

SELECT
    CASE
        WHEN DATEDIFF(
            o.order_delivered_carrier_date,
            oi.shipping_limit_date
        ) > 0
        THEN 'Seller Handed Over Late'
        ELSE 'Seller Handed Over On Time'
    END AS handover_status,
    COUNT(DISTINCT o.order_id) AS total_orders
FROM orders o
JOIN order_items oi
    ON o.order_id = oi.order_id
WHERE o.order_delivered_customer_date IS NOT NULL
  AND o.order_delivered_carrier_date IS NOT NULL
  AND oi.shipping_limit_date IS NOT NULL
  AND o.order_delivered_customer_date >
      o.order_estimated_delivery_date
GROUP BY handover_status;


-- H9: CARRIER-TO-CUSTOMER TRANSIT DURATION
-- Recovered query

SELECT
    ROUND(
        AVG(DATEDIFF(
            order_delivered_customer_date,
            order_delivered_carrier_date
        )), 2
    ) AS avg_carrier_delivery_days,
    MAX(DATEDIFF(
        order_delivered_customer_date,
        order_delivered_carrier_date
    )) AS max_carrier_delivery_days
FROM orders
WHERE order_delivered_customer_date IS NOT NULL
  AND order_delivered_carrier_date IS NOT NULL;


-- H10: ORDERS TAKING MORE THAN 30 DAYS AFTER HANDOVER
-- Recovered query

SELECT
    COUNT(*) AS orders_over_30_days,
    ROUND(
        AVG(DATEDIFF(
            order_delivered_customer_date,
            order_delivered_carrier_date
        )), 2
    ) AS avg_days
FROM orders
WHERE order_delivered_customer_date IS NOT NULL
  AND order_delivered_carrier_date IS NOT NULL
  AND DATEDIFF(
      order_delivered_customer_date,
      order_delivered_carrier_date
  ) > 30;


-- ============================================================
-- END OF ANALYSIS
-- ============================================================
