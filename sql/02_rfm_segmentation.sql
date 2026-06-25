-- RFM segmentation. Score recency, frequency and monetary into quintiles with
-- NTILE(5), then bucket into segments. Grouped on customer_unique_id.

WITH rfm AS (
    SELECT c.customer_unique_id,
           MAX(o.order_purchase_timestamp)  AS last_order,
           COUNT(DISTINCT o.order_id)        AS frequency,
           SUM(p.payment_value)              AS monetary
    FROM orders o
    JOIN customers c      ON o.customer_id = c.customer_id
    JOIN order_payments p ON o.order_id    = p.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_unique_id
),
scored AS (
    SELECT customer_unique_id,
           last_order,
           frequency,
           monetary,
           NTILE(5) OVER (ORDER BY last_order ASC) AS r_score,  -- newer = higher
           NTILE(5) OVER (ORDER BY frequency  ASC) AS f_score,
           NTILE(5) OVER (ORDER BY monetary   ASC) AS m_score
    FROM rfm
)
SELECT customer_unique_id,
       last_order,
       frequency,
       monetary,
       r_score,
       f_score,
       m_score,
       CASE
         WHEN r_score >= 4 AND f_score >= 4 THEN 'Champions'
         WHEN r_score >= 3 AND f_score >= 3 THEN 'Loyal'
         WHEN r_score >= 4 AND f_score <= 2 THEN 'New / Promising'
         WHEN r_score <= 2 AND f_score >= 3 THEN 'At Risk'
         ELSE 'Hibernating'
       END AS segment
FROM scored
ORDER BY monetary DESC;
