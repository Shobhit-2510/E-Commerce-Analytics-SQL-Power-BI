-- For repeat customers, the gap between consecutive orders. ROW_NUMBER sequences
-- each person's orders; LEAD looks ahead to the next one. customer_unique_id.

WITH person_orders AS (
    SELECT c.customer_unique_id,
           o.order_id,
           o.order_purchase_timestamp,
           ROW_NUMBER() OVER (PARTITION BY c.customer_unique_id
                              ORDER BY o.order_purchase_timestamp) AS order_seq,
           LEAD(o.order_purchase_timestamp) OVER (PARTITION BY c.customer_unique_id
                              ORDER BY o.order_purchase_timestamp) AS next_order_ts
    FROM orders o
    JOIN customers c ON o.customer_id = c.customer_id
    WHERE o.order_status = 'delivered'
)
SELECT customer_unique_id,
       order_seq,
       order_purchase_timestamp,
       next_order_ts,
       ROUND(EXTRACT(EPOCH FROM (next_order_ts - order_purchase_timestamp))
             / 86400.0, 1) AS days_to_next_order
FROM person_orders
WHERE next_order_ts IS NOT NULL
ORDER BY customer_unique_id, order_seq;
