-- For repeat customers, the gap between consecutive orders. ROW_NUMBER sequences
-- each person's orders; LEAD looks ahead to the next one. customer_unique_id.

WITH person_orders AS (                                             -- CTE: number each person's orders and find the next one.
    SELECT c.customer_unique_id,                                   -- the per-person id
           o.order_id,                                            -- the order id
           o.order_purchase_timestamp,                            -- when this order was placed
           ROW_NUMBER() OVER (PARTITION BY c.customer_unique_id    -- number the orders 1, 2, 3... within each person...
                              ORDER BY o.order_purchase_timestamp) AS order_seq,        -- ...ordered from earliest to latest
           LEAD(o.order_purchase_timestamp) OVER (PARTITION BY c.customer_unique_id     -- LEAD peeks at the NEXT order's date...
                              ORDER BY o.order_purchase_timestamp) AS next_order_ts     -- ...for the same person, in date order
    FROM orders o                                                  -- from orders
    JOIN customers c ON o.customer_id = c.customer_id              -- joined to customers (to get the per-person id)
    WHERE o.order_status = 'delivered'                           -- only delivered orders
)
SELECT customer_unique_id,                                         -- final output: the person id
       order_seq,                                                 -- which order number this is for that person (1 = first)
       order_purchase_timestamp,                                  -- when this order happened
       next_order_ts,                                             -- when their next order happened
       ROUND(EXTRACT(EPOCH FROM (next_order_ts - order_purchase_timestamp))  -- gap between the two orders in seconds (EXTRACT EPOCH)...
             / 86400.0, 1) AS days_to_next_order                  -- ...divided by 86400 to convert seconds into days
FROM person_orders                                                -- read from the CTE above
WHERE next_order_ts IS NOT NULL                                   -- drop the last order per person (it has no "next" order)
ORDER BY customer_unique_id, order_seq;                           -- sort by person, then by order sequence
