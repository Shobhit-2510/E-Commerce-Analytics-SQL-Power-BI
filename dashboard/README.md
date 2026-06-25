# Dashboard

Built from CSV exports rather than a live DB connection, so no gateway setup is
needed.

## 1. Export the data

```
python src/export_results.py
```

This writes one CSV per visual to `dashboard/exports/`:

| File | Visual |
|---|---|
| `cohort_retention.csv`        | Cohort retention heatmap |
| `rfm_segments.csv`            | RFM segment size vs revenue |
| `order_status_funnel.csv`     | Order status funnel |
| `delivery_vs_review.csv`      | Late delivery vs review score |
| `mom_revenue.csv`             | Revenue trend and MoM growth |
| `top_categories_by_state.csv` | Top categories by state |

## 2. Build in Power BI Desktop

Import the CSVs (Get Data > Text/CSV) and build:

- **Cohort retention heatmap** — Matrix: `cohort_month` rows, `month_offset`
  columns, `pct_of_cohort` values, with a conditional-formatting colour scale.
  Filter `month_offset` to 1-12 so month 0 (always 100%) doesn't flatten the scale.
- **RFM segments** — clustered column of `pct_customers` and `pct_revenue` per `segment`.
- **Order funnel** — funnel of `orders` by `order_status`; plus a clustered
  column from `delivery_vs_review` (avg score, on-time vs late).
- **Revenue trend** — line + column of `revenue` and `running_total_revenue` by `month`.

Add a summary page with KPI cards (total revenue, orders, % late, avg review score).

## 3. Publish

Publish to the Power BI Service, or export to `screenshots/`. A PDF of the
current report is in `screenshots/dashboard.pdf`.

Live report: _add link_
