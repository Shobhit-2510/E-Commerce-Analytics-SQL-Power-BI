-- Month-over-month revenue with a running total and growth %.

WITH monthly AS (
    SELECT DATE_TRUNC('month', o.order_purchase_timestamp) AS month,
           SUM(p.payment_value)                            AS revenue,
           COUNT(DISTINCT o.order_id)                      AS orders
    FROM orders o
    JOIN order_payments p ON o.order_id = p.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY 1
)
SELECT month,
       revenue,
       orders,
       SUM(revenue) OVER (ORDER BY month)  AS running_total_revenue,
       LAG(revenue) OVER (ORDER BY month)  AS prev_month_revenue,
       ROUND(100.0 * (revenue - LAG(revenue) OVER (ORDER BY month))
             / NULLIF(LAG(revenue) OVER (ORDER BY month), 0), 2) AS mom_growth_pct
FROM monthly
ORDER BY month;
