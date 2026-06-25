# E-Commerce Analytics: Olist (SQL + Power BI)

Customer analytics on the [Olist Brazilian e-commerce dataset](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)
(~100K orders across 9 related tables). The data is modelled in PostgreSQL,
analysed with a set of SQL queries, and visualised in a Power BI dashboard.

Dashboard: [dashboard/screenshots/dashboard.pdf](dashboard/screenshots/dashboard.pdf)

## A note on the dataset

In Olist, `customers.customer_id` is unique per *order*, not per person: the
same shopper gets a new `customer_id` every time they buy. The stable
per-person identifier is `customer_unique_id`. All retention, repeat-purchase
and RFM logic here joins `orders` to `customers` and groups by
`customer_unique_id`. Grouping by `customer_id` instead would make every
customer look like a one-time buyer.

## Structure

```
sql/        schema + analysis queries
src/        load_data.py (loader), export_results.py (CSV export), db.py (connection)
data/       Olist CSVs go here (not committed)
dashboard/  Power BI build notes, exported result CSVs, screenshots
```

## Setup

1. Create a Postgres database (this used Supabase's free tier) and copy the
   connection string.
2. `cp .env.example .env` and set `DATABASE_URL`.
3. `pip install -r requirements.txt`
4. Download the dataset into `data/` (see [data/README.md](data/README.md)).
5. `python src/load_data.py`

## Queries

| File | Analysis |
|---|---|
| `01_cohort_retention.sql`        | Monthly cohort retention |
| `02_rfm_segmentation.sql`        | RFM segmentation (recency / frequency / monetary) |
| `03_order_funnel.sql`            | Order status funnel, delivery timing, late delivery vs reviews |
| `04_mom_revenue.sql`             | Month-over-month revenue, running total |
| `05_category_rankings.sql`       | Top product categories by state |
| `06_customer_order_sequence.sql` | First vs latest order, gap between reorders |

## Dashboard

`python src/export_results.py` writes one CSV per visual to
`dashboard/exports/`. Power BI imports those. Build notes are in
[dashboard/README.md](dashboard/README.md).

Live report: _add Power BI link_

## Findings

Figures are from the loaded data: ~96.5K delivered orders, ~$15.4M revenue,
Oct 2016 to Aug 2018.

1. **Late delivery is the main driver of bad reviews.** About 8% of delivered
   orders arrive after their estimated date. Those late orders average 2.6
   stars vs 4.3 for on-time, and 54% of them get a 1-2 star rating (vs 9% when
   on-time). Delivery reliability is the biggest lever on satisfaction.

2. **Revenue isn't concentrated in a loyal core.** Champions are 16% of
   customers but only 17% of revenue, and revenue tracks customer count almost
   1:1 across every RFM segment because nearly everyone buys once. The largest
   revenue pool is At Risk + Hibernating customers (~48% of customers, ~47% of
   revenue), so spend is better aimed at winning lapsed buyers back than at
   tiering a small repeat base.

3. **Growth has been acquisition-led and is flattening.** Month-1 retention is
   under 0.7% in every cohort, so the ~3.5x revenue growth through 2017 came
   almost entirely from new customers. Monthly growth flattened to roughly 0%
   across 2018. Repeat demand, not more acquisition, is the cheaper path to
   growth from here.

## Stack

PostgreSQL (Supabase), Python (psycopg2, pandas), Power BI.
