-- Monthly cohort retention: of the customers acquired in a given month, how many
-- order again in later months. Grouped on customer_unique_id, not customer_id.
-- month_offset 0 is the acquisition month; pivot the result into a heatmap.

WITH first_purchase AS (
    SELECT c.customer_unique_id,
           DATE_TRUNC('month', MIN(o.order_purchase_timestamp)) AS cohort_month
    FROM orders o
    JOIN customers c ON o.customer_id = c.customer_id
    GROUP BY c.customer_unique_id
),
activity AS (
    SELECT DISTINCT c.customer_unique_id,
           DATE_TRUNC('month', o.order_purchase_timestamp) AS activity_month
    FROM orders o
    JOIN customers c ON o.customer_id = c.customer_id
),
cohort_activity AS (
    SELECT f.cohort_month,
           (EXTRACT(YEAR  FROM a.activity_month) - EXTRACT(YEAR  FROM f.cohort_month)) * 12
         + (EXTRACT(MONTH FROM a.activity_month) - EXTRACT(MONTH FROM f.cohort_month)) AS month_offset,
           a.customer_unique_id
    FROM first_purchase f
    JOIN activity a ON f.customer_unique_id = a.customer_unique_id
)
SELECT cohort_month,
       month_offset,
       COUNT(DISTINCT customer_unique_id) AS active_customers,
       ROUND(100.0 * COUNT(DISTINCT customer_unique_id)
             / MAX(COUNT(DISTINCT customer_unique_id)) OVER (PARTITION BY cohort_month), 2)
             AS pct_of_cohort
FROM cohort_activity
GROUP BY cohort_month, month_offset
ORDER BY cohort_month, month_offset;
