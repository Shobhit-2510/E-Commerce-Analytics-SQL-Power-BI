-- Schema for the Olist dataset. Drops and recreates everything, parent tables
-- first so foreign keys resolve during load.
-- Note: customer_id is per-order; customer_unique_id is the per-person key.
-- (In SQL, any text after "--" on a line is a comment and is ignored by the database.)

-- Delete the old tables first (if they exist) so we can rebuild them cleanly.
-- CASCADE also removes anything that depends on the table being dropped.
DROP TABLE IF EXISTS order_items        CASCADE;   -- line items belonging to orders
DROP TABLE IF EXISTS order_payments     CASCADE;   -- payments belonging to orders
DROP TABLE IF EXISTS order_reviews      CASCADE;   -- reviews belonging to orders
DROP TABLE IF EXISTS orders             CASCADE;   -- the orders themselves
DROP TABLE IF EXISTS customers          CASCADE;   -- the customers
DROP TABLE IF EXISTS products           CASCADE;   -- the products
DROP TABLE IF EXISTS sellers            CASCADE;   -- the sellers
DROP TABLE IF EXISTS geolocation        CASCADE;   -- zip-code latitude/longitude data
DROP TABLE IF EXISTS product_category_name_translation CASCADE;  -- category name translations

-- CREATE TABLE defines a new, empty table and the columns (fields) it will hold.
CREATE TABLE customers (
    customer_id              text PRIMARY KEY,   -- unique id for this customer row (PRIMARY KEY = the unique identifier)
    customer_unique_id       text NOT NULL,      -- the real per-person id (NOT NULL = must always have a value)
    customer_zip_code_prefix int,               -- first digits of the customer's zip code (int = whole number)
    customer_city            text,              -- customer's city name (text = words/letters)
    customer_state           text               -- customer's state (e.g. 'SP')
);

CREATE TABLE sellers (
    seller_id              text PRIMARY KEY,     -- unique id for each seller
    seller_zip_code_prefix int,                 -- first digits of the seller's zip code
    seller_city            text,                -- seller's city name
    seller_state           text                 -- seller's state
);

CREATE TABLE products (
    product_id                 text PRIMARY KEY, -- unique id for each product
    product_category_name      text,            -- product category (in Portuguese)
    product_name_lenght        int,    -- misspelled in source CSV   (number of characters in the product name)
    product_description_lenght int,             -- number of characters in the description (also misspelled in source)
    product_photos_qty         int,             -- how many photos the product listing has
    product_weight_g           numeric,         -- weight in grams (numeric = a number that can have decimals)
    product_length_cm          numeric,         -- length in centimeters
    product_height_cm          numeric,         -- height in centimeters
    product_width_cm           numeric          -- width in centimeters
);

CREATE TABLE product_category_name_translation (
    product_category_name         text PRIMARY KEY,  -- the Portuguese category name (matches products.product_category_name)
    product_category_name_english text               -- the English translation of that category name
);

-- No PK: duplicate zip prefixes and messy lat/lng. Not referenced by FKs.
CREATE TABLE geolocation (
    geolocation_zip_code_prefix int,             -- zip code prefix (can repeat, so it is not a primary key)
    geolocation_lat             numeric,         -- latitude
    geolocation_lng             numeric,         -- longitude
    geolocation_city            text,           -- city name for this zip prefix
    geolocation_state           text            -- state for this zip prefix
);

CREATE TABLE orders (
    order_id                      text PRIMARY KEY,                        -- unique id for each order
    customer_id                   text REFERENCES customers (customer_id), -- which customer placed it (REFERENCES = foreign key link)
    order_status                  text,                                    -- e.g. 'delivered', 'shipped', 'canceled'
    order_purchase_timestamp      timestamp,                               -- when the order was placed (timestamp = date + time)
    order_approved_at             timestamp,                               -- when payment was approved
    order_delivered_carrier_date  timestamp,                               -- when the order was handed to the carrier
    order_delivered_customer_date timestamp,                               -- when the customer actually received it
    order_estimated_delivery_date timestamp                                -- the delivery date promised to the customer
);

CREATE TABLE order_items (
    order_id            text REFERENCES orders (order_id),     -- which order this item belongs to
    order_item_id       int,                                   -- item number within the order (1, 2, 3, ...)
    product_id          text REFERENCES products (product_id), -- which product was bought
    seller_id           text REFERENCES sellers (seller_id),   -- which seller sold it
    shipping_limit_date timestamp,                             -- deadline for the seller to ship the item
    price               numeric,                               -- price of the item
    freight_value       numeric,                               -- shipping cost for the item
    PRIMARY KEY (order_id, order_item_id)                      -- the combination of order + item number is unique
);

CREATE TABLE order_payments (
    order_id             text REFERENCES orders (order_id),    -- which order this payment is for
    payment_sequential   int,                                  -- payment number for the order (an order can have several)
    payment_type         text,                                 -- e.g. 'credit_card', 'boleto', 'voucher'
    payment_installments int,                                  -- number of installments (payment splits)
    payment_value        numeric,                              -- amount paid
    PRIMARY KEY (order_id, payment_sequential)                 -- order + payment number together are unique
);

-- No PK: the source file has a few duplicate review_id rows.
CREATE TABLE order_reviews (
    review_id               text,                              -- id of the review (can repeat in the source file)
    order_id                text REFERENCES orders (order_id), -- which order was reviewed
    review_score            int,                               -- star rating from 1 (worst) to 5 (best)
    review_comment_title    text,                              -- short title the customer wrote (optional)
    review_comment_message  text,                              -- longer review message (optional)
    review_creation_date    timestamp,                         -- when the review survey was sent
    review_answer_timestamp timestamp                          -- when the customer answered it
);

-- Indexes make lookups/joins on these columns much faster (like a book's index).
CREATE INDEX idx_orders_customer_id   ON orders (customer_id);                  -- speed up joins from orders to customers
CREATE INDEX idx_orders_purchase_ts   ON orders (order_purchase_timestamp);     -- speed up filtering/sorting by purchase date
CREATE INDEX idx_order_items_order_id ON order_items (order_id);                -- speed up joins from items to orders
CREATE INDEX idx_payments_order_id    ON order_payments (order_id);             -- speed up joins from payments to orders
CREATE INDEX idx_reviews_order_id     ON order_reviews (order_id);              -- speed up joins from reviews to orders
CREATE INDEX idx_customers_unique_id  ON customers (customer_unique_id);        -- speed up grouping by the per-person id
