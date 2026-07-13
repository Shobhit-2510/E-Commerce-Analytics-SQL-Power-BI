-- Monthly cohort retention: of the customers acquired in a given month, how many
-- order again in later months. Grouped on customer_unique_id, not customer_id.
-- month_offset 0 is the acquisition month; pivot the result into a heatmap.
-- (Text after "--" is a comment. "WITH ... AS (...)" defines a named temporary result, called a CTE.)

WITH first_purchase AS (                                              -- CTE #1: find each customer's very first purchase month.
    SELECT c.customer_unique_id,                                     -- the per-person id
           DATE_TRUNC('month', MIN(o.order_purchase_timestamp)) AS cohort_month  -- MIN = earliest order; DATE_TRUNC snaps it to the month
    FROM orders o                                                   -- read from the orders table (aliased as "o")
    JOIN customers c ON o.customer_id = c.customer_id               -- attach each order to its customer (aliased as "c")
    GROUP BY c.customer_unique_id                                   -- one row per person
),
activity AS (                                                        -- CTE #2: every month in which each person ordered at all.
    SELECT DISTINCT c.customer_unique_id,                           -- DISTINCT removes duplicates so each person-month appears once
           DATE_TRUNC('month', o.order_purchase_timestamp) AS activity_month  -- the month of this order
    FROM orders o                                                   -- from orders
    JOIN customers c ON o.customer_id = c.customer_id               -- joined to customers
),
cohort_activity AS (                                                 -- CTE #3: measure how many months after acquisition each activity is.
    SELECT f.cohort_month,                                          -- the month the person was acquired
           (EXTRACT(YEAR  FROM a.activity_month) - EXTRACT(YEAR  FROM f.cohort_month)) * 12  -- year difference converted to months...
         + (EXTRACT(MONTH FROM a.activity_month) - EXTRACT(MONTH FROM f.cohort_month)) AS month_offset,  -- ...plus the month difference
           a.customer_unique_id                                     -- the person id
    FROM first_purchase f                                           -- start from each person's cohort month
    JOIN activity a ON f.customer_unique_id = a.customer_unique_id  -- match it to every month they were active
)
SELECT cohort_month,                                                 -- final output: the acquisition month
       month_offset,                                                -- how many months later (0 = the acquisition month itself)
       COUNT(DISTINCT customer_unique_id) AS active_customers,      -- how many unique people were active that far out
       ROUND(100.0 * COUNT(DISTINCT customer_unique_id)             -- turn that count into a percentage...
             / MAX(COUNT(DISTINCT customer_unique_id)) OVER (PARTITION BY cohort_month), 2)  -- ...of the cohort's month-0 size
             AS pct_of_cohort                                       -- name the percentage column
FROM cohort_activity                                                -- read from CTE #3
GROUP BY cohort_month, month_offset                                 -- one row per (cohort month, months-later) combination
ORDER BY cohort_month, month_offset;                                -- sort the output for readability
