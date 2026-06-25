"""Run the dashboard queries and write one CSV per visual to dashboard/exports/.

    python src/export_results.py
"""

from pathlib import Path

import pandas as pd

from db import get_connection

PROJECT_ROOT = Path(__file__).resolve().parent.parent
EXPORT_DIR = PROJECT_ROOT / "dashboard" / "exports"

QUERIES = {
    "cohort_retention": """
        WITH first_purchase AS (
            SELECT c.customer_unique_id,
                   DATE_TRUNC('month', MIN(o.order_purchase_timestamp)) AS cohort_month
            FROM orders o JOIN customers c ON o.customer_id = c.customer_id
            GROUP BY c.customer_unique_id
        ),
        activity AS (
            SELECT DISTINCT c.customer_unique_id,
                   DATE_TRUNC('month', o.order_purchase_timestamp) AS activity_month
            FROM orders o JOIN customers c ON o.customer_id = c.customer_id
        ),
        cohort_activity AS (
            SELECT f.cohort_month,
                   (EXTRACT(YEAR  FROM a.activity_month) - EXTRACT(YEAR  FROM f.cohort_month)) * 12
                 + (EXTRACT(MONTH FROM a.activity_month) - EXTRACT(MONTH FROM f.cohort_month)) AS month_offset,
                   a.customer_unique_id
            FROM first_purchase f
            JOIN activity a ON f.customer_unique_id = a.customer_unique_id
        )
        SELECT cohort_month, month_offset,
               COUNT(DISTINCT customer_unique_id) AS active_customers,
               ROUND(100.0 * COUNT(DISTINCT customer_unique_id)
                     / MAX(COUNT(DISTINCT customer_unique_id)) OVER (PARTITION BY cohort_month), 2)
                     AS pct_of_cohort
        FROM cohort_activity
        GROUP BY cohort_month, month_offset
        ORDER BY cohort_month, month_offset;
    """,

    "rfm_segments": """
        WITH rfm AS (
            SELECT c.customer_unique_id,
                   MAX(o.order_purchase_timestamp) AS last_order,
                   COUNT(DISTINCT o.order_id)       AS frequency,
                   SUM(p.payment_value)             AS monetary
            FROM orders o
            JOIN customers c      ON o.customer_id = c.customer_id
            JOIN order_payments p ON o.order_id    = p.order_id
            WHERE o.order_status = 'delivered'
            GROUP BY c.customer_unique_id
        ),
        scored AS (
            SELECT monetary,
                   NTILE(5) OVER (ORDER BY last_order ASC) AS r_score,
                   NTILE(5) OVER (ORDER BY frequency  ASC) AS f_score
            FROM rfm
        ),
        segmented AS (
            SELECT monetary,
                   CASE
                     WHEN r_score >= 4 AND f_score >= 4 THEN 'Champions'
                     WHEN r_score >= 3 AND f_score >= 3 THEN 'Loyal'
                     WHEN r_score >= 4 AND f_score <= 2 THEN 'New / Promising'
                     WHEN r_score <= 2 AND f_score >= 3 THEN 'At Risk'
                     ELSE 'Hibernating'
                   END AS segment
            FROM scored
        )
        SELECT segment,
               COUNT(*)                                                     AS customers,
               ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)           AS pct_customers,
               ROUND(SUM(monetary), 2)                                      AS revenue,
               ROUND(100.0 * SUM(monetary) / SUM(SUM(monetary)) OVER (), 2) AS pct_revenue
        FROM segmented
        GROUP BY segment
        ORDER BY revenue DESC;
    """,

    "order_status_funnel": """
        SELECT order_status,
               COUNT(*)                                           AS orders,
               ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct_of_total
        FROM orders
        GROUP BY order_status
        ORDER BY orders DESC;
    """,

    "delivery_vs_review": """
        WITH delivered AS (
            SELECT CASE WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date
                        THEN 'late' ELSE 'on_time' END AS delivery_bucket,
                   r.review_score
            FROM orders o JOIN order_reviews r ON o.order_id = r.order_id
            WHERE o.order_status = 'delivered'
              AND o.order_delivered_customer_date IS NOT NULL
              AND o.order_estimated_delivery_date IS NOT NULL
        )
        SELECT delivery_bucket,
               COUNT(*)                    AS reviews,
               ROUND(AVG(review_score), 2) AS avg_review_score,
               ROUND(100.0 * COUNT(*) FILTER (WHERE review_score <= 2) / COUNT(*), 1)
                                            AS pct_low_score_1_2
        FROM delivered
        GROUP BY delivery_bucket
        ORDER BY delivery_bucket;
    """,

    "mom_revenue": """
        WITH monthly AS (
            SELECT DATE_TRUNC('month', o.order_purchase_timestamp) AS month,
                   SUM(p.payment_value)                            AS revenue,
                   COUNT(DISTINCT o.order_id)                      AS orders
            FROM orders o JOIN order_payments p ON o.order_id = p.order_id
            WHERE o.order_status = 'delivered'
            GROUP BY 1
        )
        SELECT month, revenue, orders,
               SUM(revenue) OVER (ORDER BY month) AS running_total_revenue,
               LAG(revenue) OVER (ORDER BY month) AS prev_month_revenue,
               ROUND(100.0 * (revenue - LAG(revenue) OVER (ORDER BY month))
                     / NULLIF(LAG(revenue) OVER (ORDER BY month), 0), 2) AS mom_growth_pct
        FROM monthly
        ORDER BY month;
    """,

    "top_categories_by_state": """
        WITH csr AS (
            SELECT c.customer_state,
                   COALESCE(t.product_category_name_english, p.product_category_name, 'unknown') AS category,
                   SUM(oi.price) AS revenue,
                   COUNT(DISTINCT oi.order_id) AS orders
            FROM order_items oi
            JOIN orders o    ON oi.order_id   = o.order_id
            JOIN customers c ON o.customer_id = c.customer_id
            JOIN products p  ON oi.product_id = p.product_id
            LEFT JOIN product_category_name_translation t ON p.product_category_name = t.product_category_name
            WHERE o.order_status = 'delivered'
            GROUP BY c.customer_state, category
        ),
        ranked AS (
            SELECT customer_state, category, revenue, orders,
                   RANK() OVER (PARTITION BY customer_state ORDER BY revenue DESC) AS revenue_rank
            FROM csr
        )
        SELECT customer_state, revenue_rank, category, ROUND(revenue, 2) AS revenue, orders
        FROM ranked WHERE revenue_rank <= 3
        ORDER BY customer_state, revenue_rank;
    """,
}


def main():
    EXPORT_DIR.mkdir(parents=True, exist_ok=True)
    conn = get_connection()
    try:
        for name, sql in QUERIES.items():
            df = pd.read_sql_query(sql, conn)
            out = EXPORT_DIR / f"{name}.csv"
            df.to_csv(out, index=False)
            print(f"  wrote {out.relative_to(PROJECT_ROOT)}  ({len(df):,} rows)")
    finally:
        conn.close()


if __name__ == "__main__":
    main()
