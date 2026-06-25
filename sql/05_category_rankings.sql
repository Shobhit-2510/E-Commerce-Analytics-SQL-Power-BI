-- Top 3 product categories by revenue within each state.

WITH category_state_revenue AS (
    SELECT c.customer_state,
           COALESCE(t.product_category_name_english, p.product_category_name, 'unknown')
               AS category,
           SUM(oi.price) AS revenue,
           COUNT(DISTINCT oi.order_id) AS orders
    FROM order_items oi
    JOIN orders o     ON oi.order_id   = o.order_id
    JOIN customers c  ON o.customer_id = c.customer_id
    JOIN products p   ON oi.product_id = p.product_id
    LEFT JOIN product_category_name_translation t
           ON p.product_category_name = t.product_category_name
    WHERE o.order_status = 'delivered'
    GROUP BY c.customer_state, category
),
ranked AS (
    SELECT customer_state,
           category,
           revenue,
           orders,
           RANK()       OVER (PARTITION BY customer_state ORDER BY revenue DESC) AS revenue_rank,
           DENSE_RANK() OVER (PARTITION BY customer_state ORDER BY revenue DESC) AS revenue_dense_rank
    FROM category_state_revenue
)
SELECT customer_state,
       revenue_rank,
       category,
       ROUND(revenue, 2) AS revenue,
       orders
FROM ranked
WHERE revenue_rank <= 3
ORDER BY customer_state, revenue_rank;
