-- Top 3 product categories by revenue within each state.

WITH category_state_revenue AS (                                    -- CTE #1: total revenue per (state, category).
    SELECT c.customer_state,                                        -- the customer's state
           COALESCE(t.product_category_name_english, p.product_category_name, 'unknown')  -- use the English name, else Portuguese, else 'unknown'
               AS category,                                        -- name this the category column
           SUM(oi.price) AS revenue,                              -- total item revenue for that state+category (SUM adds prices)
           COUNT(DISTINCT oi.order_id) AS orders                  -- how many distinct orders that represents
    FROM order_items oi                                            -- from order items (one row per item bought)
    JOIN orders o     ON oi.order_id   = o.order_id                -- joined to the order it belongs to
    JOIN customers c  ON o.customer_id = c.customer_id             -- joined to the customer (to get the state)
    JOIN products p   ON oi.product_id = p.product_id              -- joined to the product (to get its category)
    LEFT JOIN product_category_name_translation t                  -- LEFT JOIN keeps the row even if no translation exists...
           ON p.product_category_name = t.product_category_name    -- ...matching on the Portuguese category name
    WHERE o.order_status = 'delivered'                            -- only count delivered orders
    GROUP BY c.customer_state, category                           -- one row per state + category
),
ranked AS (                                                        -- CTE #2: rank the categories within each state.
    SELECT customer_state,                                         -- carry the state forward
           category,                                              -- carry the category forward
           revenue,                                               -- carry the revenue forward
           orders,                                                -- carry the order count forward
           RANK()       OVER (PARTITION BY customer_state ORDER BY revenue DESC) AS revenue_rank,        -- rank per state; ties share a rank and leave gaps
           DENSE_RANK() OVER (PARTITION BY customer_state ORDER BY revenue DESC) AS revenue_dense_rank   -- same idea but ties leave no gaps
    FROM category_state_revenue                                    -- read from CTE #1
)
SELECT customer_state,                                             -- final output: the state
       revenue_rank,                                              -- the category's rank within that state (1 = highest revenue)
       category,                                                  -- the category name
       ROUND(revenue, 2) AS revenue,                             -- revenue rounded to 2 decimal places
       orders                                                    -- the order count
FROM ranked                                                       -- read from CTE #2
WHERE revenue_rank <= 3                                           -- keep only the top 3 categories per state
ORDER BY customer_state, revenue_rank;                            -- sort by state, then by rank
