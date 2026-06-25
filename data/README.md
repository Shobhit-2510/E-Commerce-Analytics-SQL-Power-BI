# Data

The raw CSVs aren't committed (~100MB). Download them and drop them here.

1. Get the [Olist Brazilian e-commerce dataset](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)
   from Kaggle and unzip it into this folder. You should have these 9 files:

```
olist_customers_dataset.csv
olist_sellers_dataset.csv
olist_products_dataset.csv
product_category_name_translation.csv
olist_geolocation_dataset.csv
olist_orders_dataset.csv
olist_order_items_dataset.csv
olist_order_payments_dataset.csv
olist_order_reviews_dataset.csv
```

2. From the project root, run `python src/load_data.py`.

Row counts after loading: ~99K orders, ~99K customers, ~112K order items, ~1M geolocation.
