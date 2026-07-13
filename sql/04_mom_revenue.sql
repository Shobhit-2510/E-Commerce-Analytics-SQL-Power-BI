-- Month-over-month revenue with a running total and growth %.
-- ("Month-over-month" compares each month with the one right before it.)

WITH monthly AS (                                                   -- CTE: roll everything up to one row per month first.
    SELECT DATE_TRUNC('month', o.order_purchase_timestamp) AS month,  -- snap each order's date down to the first of its month
           SUM(p.payment_value)                            AS revenue, -- total money paid that month (SUM adds it all up)
           COUNT(DISTINCT o.order_id)                      AS orders   -- number of distinct orders that month
    FROM orders o                                                  -- from orders
    JOIN order_payments p ON o.order_id = p.order_id               -- joined to payments (to get the amounts)
    WHERE o.order_status = 'delivered'                            -- only count delivered orders
    GROUP BY 1                                                    -- group by the 1st selected column (month)
)
SELECT month,                                                       -- final output: the month
       revenue,                                                    -- that month's revenue
       orders,                                                     -- that month's order count
       SUM(revenue) OVER (ORDER BY month)  AS running_total_revenue,  -- cumulative revenue up to and including this month
       LAG(revenue) OVER (ORDER BY month)  AS prev_month_revenue,     -- LAG pulls the previous month's revenue onto this row
       ROUND(100.0 * (revenue - LAG(revenue) OVER (ORDER BY month))   -- growth = (this month - last month)...
             / NULLIF(LAG(revenue) OVER (ORDER BY month), 0), 2) AS mom_growth_pct  -- ...divided by last month, as a %. NULLIF avoids /0
FROM monthly                                                       -- read from the CTE above
ORDER BY month;                                                    -- sort oldest month to newest
