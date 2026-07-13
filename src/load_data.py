"""Create the schema and load the Olist CSVs from data/ into Postgres.

    python src/load_data.py

Uses COPY (via copy_expert) since geolocation alone is ~1M rows.
"""
# ^ Module docstring: explains what this script does and how to run it from the terminal.

from pathlib import Path              # Standard library: an easy, cross-platform way to work with file paths.

from db import get_connection         # Import our own helper (from db.py) that opens a database connection.

PROJECT_ROOT = Path(__file__).resolve().parent.parent   # The project's top folder: this file -> src/ -> project root.
DATA_DIR = PROJECT_ROOT / "data"                        # Path to the "data" folder that holds the CSV files.
SCHEMA_FILE = PROJECT_ROOT / "sql" / "00_schema.sql"    # Path to the SQL file that creates all the empty tables.

# Loaded parent-first so foreign keys resolve.
LOAD_ORDER = [                                           # A list of (CSV file, table name) pairs, in the order to load them.
    ("olist_customers_dataset.csv", "customers"),                                   # Load customers first (other tables point to it).
    ("olist_sellers_dataset.csv", "sellers"),                                       # Then sellers.
    ("olist_products_dataset.csv", "products"),                                     # Then products.
    ("product_category_name_translation.csv", "product_category_name_translation"), # Then the category name translations.
    ("olist_geolocation_dataset.csv", "geolocation"),                               # Then geolocation (the biggest file, ~1M rows).
    ("olist_orders_dataset.csv", "orders"),                                         # Then orders (depends on customers).
    ("olist_order_items_dataset.csv", "order_items"),                               # Then order items (depends on orders/products).
    ("olist_order_payments_dataset.csv", "order_payments"),                         # Then payments (depends on orders).
    ("olist_order_reviews_dataset.csv", "order_reviews"),                           # Finally reviews (depends on orders).
]


def create_schema(conn):                                    # Function: build all the (empty) tables in the database.
    with conn.cursor() as cur:                              # Open a "cursor" (the object used to run SQL); auto-closes after.
        cur.execute(SCHEMA_FILE.read_text(encoding="utf-8"))  # Read the whole 00_schema.sql file as text and run it.
    conn.commit()                                          # Save (commit) the changes so they become permanent.


def load_csv(conn, csv_name, table):                        # Function: load one CSV file into one database table.
    path = DATA_DIR / csv_name                             # Build the full path to this CSV inside the data folder.
    if not path.exists():                                  # If that file is not actually on disk...
        raise FileNotFoundError(f"Missing {path}. See data/README.md.")  # ...stop and tell the user which file is missing.
    copy_sql = f"COPY {table} FROM STDIN WITH (FORMAT csv, HEADER true)"  # SQL command telling Postgres to bulk-load CSV data.
    with conn.cursor() as cur, open(path, "r", encoding="utf-8") as f:    # Open a cursor and the CSV file together.
        cur.copy_expert(copy_sql, f)                       # Stream the file straight into the table (very fast for big files).
    conn.commit()                                          # Save the loaded rows permanently.
    print(f"  loaded {csv_name} -> {table}")               # Print a small progress message to the terminal.


def row_counts(conn):                                       # Function: report how many rows landed in each table.
    print("\nRow counts:")                                 # Print a header line (the \n adds a blank line before it).
    with conn.cursor() as cur:                             # Open a cursor to run the counting queries.
        for _, table in LOAD_ORDER:                        # Loop over each table name (the "_" ignores the CSV name).
            cur.execute(f"SELECT COUNT(*) FROM {table}")   # Ask the database how many rows the table has.
            print(f"  {table:<40} {cur.fetchone()[0]:>10,}")  # Print the table name (left-aligned) and its count (with commas).


def main():                                                 # The main function that ties everything together.
    conn = get_connection()                                # Open one database connection to reuse for all steps.
    try:                                                   # Try/finally makes sure we always close the connection.
        create_schema(conn)                                # Step 1: create the empty tables.
        for csv_name, table in LOAD_ORDER:                 # Step 2: go through each CSV/table pair in order...
            load_csv(conn, csv_name, table)                # ...and load that CSV into its table.
        row_counts(conn)                                   # Step 3: print how many rows are now in each table.
    finally:                                               # No matter what happened above (success or error)...
        conn.close()                                       # ...close the database connection to free resources.


if __name__ == "__main__":                                  # Only run the code below when this file is run directly.
    main()                                                 # Start the program by calling main().
