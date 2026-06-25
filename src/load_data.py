"""Create the schema and load the Olist CSVs from data/ into Postgres.

    python src/load_data.py

Uses COPY (via copy_expert) since geolocation alone is ~1M rows.
"""

from pathlib import Path

from db import get_connection

PROJECT_ROOT = Path(__file__).resolve().parent.parent
DATA_DIR = PROJECT_ROOT / "data"
SCHEMA_FILE = PROJECT_ROOT / "sql" / "00_schema.sql"

# Loaded parent-first so foreign keys resolve.
LOAD_ORDER = [
    ("olist_customers_dataset.csv", "customers"),
    ("olist_sellers_dataset.csv", "sellers"),
    ("olist_products_dataset.csv", "products"),
    ("product_category_name_translation.csv", "product_category_name_translation"),
    ("olist_geolocation_dataset.csv", "geolocation"),
    ("olist_orders_dataset.csv", "orders"),
    ("olist_order_items_dataset.csv", "order_items"),
    ("olist_order_payments_dataset.csv", "order_payments"),
    ("olist_order_reviews_dataset.csv", "order_reviews"),
]


def create_schema(conn):
    with conn.cursor() as cur:
        cur.execute(SCHEMA_FILE.read_text(encoding="utf-8"))
    conn.commit()


def load_csv(conn, csv_name, table):
    path = DATA_DIR / csv_name
    if not path.exists():
        raise FileNotFoundError(f"Missing {path}. See data/README.md.")
    copy_sql = f"COPY {table} FROM STDIN WITH (FORMAT csv, HEADER true)"
    with conn.cursor() as cur, open(path, "r", encoding="utf-8") as f:
        cur.copy_expert(copy_sql, f)
    conn.commit()
    print(f"  loaded {csv_name} -> {table}")


def row_counts(conn):
    print("\nRow counts:")
    with conn.cursor() as cur:
        for _, table in LOAD_ORDER:
            cur.execute(f"SELECT COUNT(*) FROM {table}")
            print(f"  {table:<40} {cur.fetchone()[0]:>10,}")


def main():
    conn = get_connection()
    try:
        create_schema(conn)
        for csv_name, table in LOAD_ORDER:
            load_csv(conn, csv_name, table)
        row_counts(conn)
    finally:
        conn.close()


if __name__ == "__main__":
    main()
