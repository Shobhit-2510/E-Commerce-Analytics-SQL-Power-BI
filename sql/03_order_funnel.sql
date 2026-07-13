-- Order status funnel, delivery stage timing, and late delivery vs review score.
-- Run each section separately.
-- (This file has three separate queries, labelled 3a, 3b and 3c.)

-- 3a. Share of orders by status.
SELECT order_status,                                                 -- the status value (e.g. 'delivered', 'shipped')
       COUNT(*)                                            AS orders,        -- how many orders have this status (COUNT(*) counts rows)
       ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)  AS pct_of_total   -- that count as a percentage of all orders
FROM orders                                                         -- read from the orders table
GROUP BY order_status                                               -- one row per status
ORDER BY orders DESC;                                               -- most common status first


-- 3b. Median hours at each delivery stage (delivered orders only).
SELECT
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (                       -- PERCENTILE_CONT(0.5) = the median (middle value)
        ORDER BY EXTRACT(EPOCH FROM (order_approved_at - order_purchase_timestamp)) / 3600.0  -- time gap in hours (EPOCH=seconds, /3600=hours)
    )::numeric, 1) AS median_hrs_purchase_to_approval,             -- median hours from purchase to payment approval
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (
        ORDER BY EXTRACT(EPOCH FROM (order_delivered_carrier_date - order_approved_at)) / 3600.0  -- approval -> handed to carrier, in hours
    )::numeric, 1) AS median_hrs_approval_to_carrier,             -- median hours from approval to carrier pickup
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (
        ORDER BY EXTRACT(EPOCH FROM (order_delivered_customer_date - order_delivered_carrier_date)) / 3600.0  -- carrier -> customer, in hours
    )::numeric, 1) AS median_hrs_carrier_to_customer,            -- median hours from carrier pickup to customer delivery
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP (
        ORDER BY EXTRACT(EPOCH FROM (order_delivered_customer_date - order_purchase_timestamp)) / 3600.0  -- whole journey, in hours
    )::numeric, 1) AS median_hrs_total_purchase_to_delivery      -- median hours from purchase all the way to delivery
FROM orders                                                        -- read from the orders table
WHERE order_status = 'delivered'                                   -- only look at orders that were delivered
  AND order_approved_at             IS NOT NULL                    -- and that have an approval time recorded
  AND order_delivered_carrier_date  IS NOT NULL                    -- and a carrier pickup time
  AND order_delivered_customer_date IS NOT NULL;                   -- and a customer delivery time


-- 3c. Late delivery vs review score. "Late" = delivered after the estimate.
WITH delivered AS (                                                 -- CTE: label each delivered order as 'late' or 'on_time'.
    SELECT o.order_id,                                             -- the order id
           CASE                                                   -- CASE decides which bucket the order falls into...
             WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date  -- if delivered after the promised date...
               THEN 'late'                                        -- ...call it 'late'
             ELSE 'on_time'                                       -- otherwise 'on_time'
           END AS delivery_bucket,                               -- name this label column
           r.review_score                                        -- the star rating for the order
    FROM orders o                                                -- from orders
    JOIN order_reviews r ON o.order_id = r.order_id              -- joined to its review
    WHERE o.order_status = 'delivered'                           -- only delivered orders
      AND o.order_delivered_customer_date IS NOT NULL            -- that actually have a delivery date
      AND o.order_estimated_delivery_date IS NOT NULL            -- and an estimated delivery date to compare against
)
SELECT delivery_bucket,                                            -- final output: 'late' or 'on_time'
       COUNT(*)                                                          AS reviews,           -- how many reviews in that bucket
       ROUND(AVG(review_score), 2)                                       AS avg_review_score,  -- the average star rating (AVG = mean)
       ROUND(100.0 * COUNT(*) FILTER (WHERE review_score <= 2)           -- count only the low (1-2 star) reviews...
             / COUNT(*), 1)                                              AS pct_low_score_1_2  -- ...as a percentage of all reviews in the bucket
FROM delivered                                                    -- read from the CTE above
GROUP BY delivery_bucket                                          -- one row per bucket
ORDER BY delivery_bucket;                                         -- sort the two buckets alphabetically
