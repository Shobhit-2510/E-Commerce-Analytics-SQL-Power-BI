-- RFM segmentation. Score recency, frequency and monetary into quintiles with
-- NTILE(5), then bucket into segments. Grouped on customer_unique_id.
-- (RFM = Recency = how recently they bought, Frequency = how often, Monetary = how much they spent.)

WITH rfm AS (                                                        -- CTE #1: compute R, F and M values per person.
    SELECT c.customer_unique_id,                                    -- the per-person id
           MAX(o.order_purchase_timestamp)  AS last_order,          -- Recency: the most recent order date (MAX = latest)
           COUNT(DISTINCT o.order_id)        AS frequency,          -- Frequency: how many distinct orders they placed
           SUM(p.payment_value)              AS monetary            -- Monetary: total amount they paid
    FROM orders o                                                  -- from orders
    JOIN customers c      ON o.customer_id = c.customer_id          -- joined to customers (to get the per-person id)
    JOIN order_payments p ON o.order_id    = p.order_id             -- joined to payments (to get amounts)
    WHERE o.order_status = 'delivered'                             -- only count orders that were actually delivered
    GROUP BY c.customer_unique_id                                   -- one row per person
),
scored AS (                                                         -- CTE #2: turn each raw value into a 1-5 score.
    SELECT customer_unique_id,                                      -- carry the person id forward
           last_order,                                             -- carry the recency date forward
           frequency,                                              -- carry the frequency forward
           monetary,                                               -- carry the monetary total forward
           NTILE(5) OVER (ORDER BY last_order ASC) AS r_score,  -- newer = higher   -- NTILE(5) splits people into 5 equal groups (quintiles)
           NTILE(5) OVER (ORDER BY frequency  ASC) AS f_score,     -- 5 = most frequent buyers, 1 = least frequent
           NTILE(5) OVER (ORDER BY monetary   ASC) AS m_score      -- 5 = biggest spenders, 1 = smallest
    FROM rfm                                                       -- read from CTE #1
)
SELECT customer_unique_id,                                          -- final output: the person id
       last_order,                                                 -- their most recent order date
       frequency,                                                  -- their order count
       monetary,                                                   -- their total spend
       r_score,                                                    -- recency score (1-5)
       f_score,                                                    -- frequency score (1-5)
       m_score,                                                    -- monetary score (1-5)
       CASE                                                        -- CASE assigns a segment name based on the scores...
         WHEN r_score >= 4 AND f_score >= 4 THEN 'Champions'       -- recent AND frequent = best customers
         WHEN r_score >= 3 AND f_score >= 3 THEN 'Loyal'           -- fairly recent and fairly frequent
         WHEN r_score >= 4 AND f_score <= 2 THEN 'New / Promising'  -- recent but not yet frequent (newcomers)
         WHEN r_score <= 2 AND f_score >= 3 THEN 'At Risk'         -- used to buy often but not recently
         ELSE 'Hibernating'                                        -- everyone else (inactive)
       END AS segment                                             -- name the resulting segment column
FROM scored                                                        -- read from CTE #2
ORDER BY monetary DESC;                                             -- sort biggest spenders first
