-- Order status funnel, delivery stage timing, and late delivery vs review score.
-- Run each section separately.

-- 3a. Share of orders by status.
SELECT order_status,
       COUNT(*)                                            AS orders,
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)  AS pct_of_total
FROM orders
GROUP BY order_status
ORDER BY orders DESC;


-- 3b. Median hours at each delivery stage (delivered orders only).
SELECT
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (
        ORDER BY EXTRACT(EPOCH FROM (order_approved_at - order_purchase_timestamp)) / 3600.0
    )::numeric, 1) AS median_hrs_purchase_to_approval,
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (
        ORDER BY EXTRACT(EPOCH FROM (order_delivered_carrier_date - order_approved_at)) / 3600.0
    )::numeric, 1) AS median_hrs_approval_to_carrier,
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (
        ORDER BY EXTRACT(EPOCH FROM (order_delivered_customer_date - order_delivered_carrier_date)) / 3600.0
    )::numeric, 1) AS median_hrs_carrier_to_customer,
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (
        ORDER BY EXTRACT(EPOCH FROM (order_delivered_customer_date - order_purchase_timestamp)) / 3600.0
    )::numeric, 1) AS median_hrs_total_purchase_to_delivery
FROM orders
WHERE order_status = 'delivered'
  AND order_approved_at             IS NOT NULL
  AND order_delivered_carrier_date  IS NOT NULL
  AND order_delivered_customer_date IS NOT NULL;


-- 3c. Late delivery vs review score. "Late" = delivered after the estimate.
WITH delivered AS (
    SELECT o.order_id,
           CASE
             WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date
               THEN 'late'
             ELSE 'on_time'
           END AS delivery_bucket,
           r.review_score
    FROM orders o
    JOIN order_reviews r ON o.order_id = r.order_id
    WHERE o.order_status = 'delivered'
      AND o.order_delivered_customer_date IS NOT NULL
      AND o.order_estimated_delivery_date IS NOT NULL
)
SELECT delivery_bucket,
       COUNT(*)                                                          AS reviews,
       ROUND(AVG(review_score), 2)                                       AS avg_review_score,
       ROUND(100.0 * COUNT(*) FILTER (WHERE review_score <= 2)
             / COUNT(*), 1)                                              AS pct_low_score_1_2
FROM delivered
GROUP BY delivery_bucket
ORDER BY delivery_bucket;
