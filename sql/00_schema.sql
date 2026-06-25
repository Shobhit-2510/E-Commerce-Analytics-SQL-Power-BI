-- Schema for the Olist dataset. Drops and recreates everything, parent tables
-- first so foreign keys resolve during load.
-- Note: customer_id is per-order; customer_unique_id is the per-person key.

DROP TABLE IF EXISTS order_items        CASCADE;
DROP TABLE IF EXISTS order_payments     CASCADE;
DROP TABLE IF EXISTS order_reviews      CASCADE;
DROP TABLE IF EXISTS orders             CASCADE;
DROP TABLE IF EXISTS customers          CASCADE;
DROP TABLE IF EXISTS products           CASCADE;
DROP TABLE IF EXISTS sellers            CASCADE;
DROP TABLE IF EXISTS geolocation        CASCADE;
DROP TABLE IF EXISTS product_category_name_translation CASCADE;

CREATE TABLE customers (
    customer_id              text PRIMARY KEY,
    customer_unique_id       text NOT NULL,
    customer_zip_code_prefix int,
    customer_city            text,
    customer_state           text
);

CREATE TABLE sellers (
    seller_id              text PRIMARY KEY,
    seller_zip_code_prefix int,
    seller_city            text,
    seller_state           text
);

CREATE TABLE products (
    product_id                 text PRIMARY KEY,
    product_category_name      text,
    product_name_lenght        int,    -- misspelled in source CSV
    product_description_lenght int,
    product_photos_qty         int,
    product_weight_g           numeric,
    product_length_cm          numeric,
    product_height_cm          numeric,
    product_width_cm           numeric
);

CREATE TABLE product_category_name_translation (
    product_category_name         text PRIMARY KEY,
    product_category_name_english text
);

-- No PK: duplicate zip prefixes and messy lat/lng. Not referenced by FKs.
CREATE TABLE geolocation (
    geolocation_zip_code_prefix int,
    geolocation_lat             numeric,
    geolocation_lng             numeric,
    geolocation_city            text,
    geolocation_state           text
);

CREATE TABLE orders (
    order_id                      text PRIMARY KEY,
    customer_id                   text REFERENCES customers (customer_id),
    order_status                  text,
    order_purchase_timestamp      timestamp,
    order_approved_at             timestamp,
    order_delivered_carrier_date  timestamp,
    order_delivered_customer_date timestamp,
    order_estimated_delivery_date timestamp
);

CREATE TABLE order_items (
    order_id            text REFERENCES orders (order_id),
    order_item_id       int,
    product_id          text REFERENCES products (product_id),
    seller_id           text REFERENCES sellers (seller_id),
    shipping_limit_date timestamp,
    price               numeric,
    freight_value       numeric,
    PRIMARY KEY (order_id, order_item_id)
);

CREATE TABLE order_payments (
    order_id             text REFERENCES orders (order_id),
    payment_sequential   int,
    payment_type         text,
    payment_installments int,
    payment_value        numeric,
    PRIMARY KEY (order_id, payment_sequential)
);

-- No PK: the source file has a few duplicate review_id rows.
CREATE TABLE order_reviews (
    review_id               text,
    order_id                text REFERENCES orders (order_id),
    review_score            int,
    review_comment_title    text,
    review_comment_message  text,
    review_creation_date    timestamp,
    review_answer_timestamp timestamp
);

CREATE INDEX idx_orders_customer_id   ON orders (customer_id);
CREATE INDEX idx_orders_purchase_ts   ON orders (order_purchase_timestamp);
CREATE INDEX idx_order_items_order_id ON order_items (order_id);
CREATE INDEX idx_payments_order_id    ON order_payments (order_id);
CREATE INDEX idx_reviews_order_id     ON order_reviews (order_id);
CREATE INDEX idx_customers_unique_id  ON customers (customer_unique_id);
