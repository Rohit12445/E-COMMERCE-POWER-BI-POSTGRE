# E-COMMERCE-POWER-BI-POSTGRE
CREATE DATABASE ecommerce_analytics
    WITH ENCODING = 'UTF8'
    TEMPLATE = template0;
BEGIN;

CREATE TABLE customers (
    customer_id VARCHAR(32) PRIMARY KEY,
    customer_unique_id VARCHAR(32) NOT NULL,
    customer_zip_code_prefix INTEGER,
    customer_city TEXT,
    customer_state CHAR(2)
);

CREATE TABLE geolocation (
    geolocation_zip_code_prefix INTEGER,
    geolocation_lat NUMERIC(10, 7),
    geolocation_lng NUMERIC(10, 7),
    geolocation_city TEXT,
    geolocation_state CHAR(2)
);

CREATE TABLE products (
    product_id VARCHAR(32) PRIMARY KEY,
    product_category_name TEXT,
    product_name_length INTEGER,
    product_description_length INTEGER,
    product_photos_qty INTEGER,
    product_weight_g INTEGER,
    product_length_cm INTEGER,
    product_height_cm INTEGER,
    product_width_cm INTEGER
);

CREATE TABLE sellers (
    seller_id VARCHAR(32) PRIMARY KEY,
    seller_zip_code_prefix INTEGER,
    seller_city TEXT,
    seller_state CHAR(2)
);

CREATE TABLE category_translation (
    product_category_name TEXT PRIMARY KEY,
    product_category_name_english TEXT
);

CREATE TABLE orders (
    order_id VARCHAR(32) PRIMARY KEY,
    customer_id VARCHAR(32) NOT NULL,
    order_status TEXT NOT NULL,
    order_purchase_timestamp TIMESTAMP,
    order_approved_at TIMESTAMP,
    order_delivered_carrier_date TIMESTAMP,
    order_delivered_customer_date TIMESTAMP,
    order_estimated_delivery_date TIMESTAMP,
    CONSTRAINT fk_orders_customer
        FOREIGN KEY (customer_id)
        REFERENCES customers(customer_id)
);

CREATE TABLE order_items (
    order_id VARCHAR(32) NOT NULL,
    order_item_id INTEGER NOT NULL,
    product_id VARCHAR(32) NOT NULL,
    seller_id VARCHAR(32) NOT NULL,
    shipping_limit_date TIMESTAMP,
    price NUMERIC(12, 2) CHECK (price >= 0),
    freight_value NUMERIC(12, 2) CHECK (freight_value >= 0),
    CONSTRAINT pk_order_items
        PRIMARY KEY (order_id, order_item_id),
    CONSTRAINT fk_items_order
        FOREIGN KEY (order_id) REFERENCES orders(order_id),
    CONSTRAINT fk_items_product
        FOREIGN KEY (product_id) REFERENCES products(product_id),
    CONSTRAINT fk_items_seller
        FOREIGN KEY (seller_id) REFERENCES sellers(seller_id)
);

CREATE TABLE order_payments (
    order_id VARCHAR(32) NOT NULL,
    payment_sequential INTEGER NOT NULL,
    payment_type TEXT,
    payment_installments INTEGER,
    payment_value NUMERIC(12, 2),
    CONSTRAINT pk_order_payments
        PRIMARY KEY (order_id, payment_sequential),
    CONSTRAINT fk_payments_order
        FOREIGN KEY (order_id) REFERENCES orders(order_id),
    CONSTRAINT chk_payment_installments
        CHECK (payment_installments >= 0),
    CONSTRAINT chk_payment_value
        CHECK (payment_value >= 0)
);

-- A review ID is not assumed to be globally unique without validation.
CREATE TABLE order_reviews (
    review_id VARCHAR(32) NOT NULL,
    order_id VARCHAR(32) NOT NULL,
    review_score INTEGER CHECK (review_score BETWEEN 1 AND 5),
    review_comment_title TEXT,
    review_comment_message TEXT,
    review_creation_date TIMESTAMP,
    review_answer_timestamp TIMESTAMP,
    CONSTRAINT fk_reviews_order
        FOREIGN KEY (order_id) REFERENCES orders(order_id)
);

CREATE INDEX idx_customers_unique_id
    ON customers(customer_unique_id);
CREATE INDEX idx_customers_location
    ON customers(customer_state, customer_city);
CREATE INDEX idx_orders_customer
    ON orders(customer_id);
CREATE INDEX idx_orders_purchase_date
    ON orders(order_purchase_timestamp);
CREATE INDEX idx_orders_status
    ON orders(order_status);
CREATE INDEX idx_items_product
    ON order_items(product_id);
CREATE INDEX idx_items_seller
    ON order_items(seller_id);
CREATE INDEX idx_payments_order
    ON order_payments(order_id);
CREATE INDEX idx_reviews_order
    ON order_reviews(order_id);
CREATE INDEX idx_reviews_review_id
    ON order_reviews(review_id);
CREATE INDEX idx_products_category
    ON products(product_category_name);
CREATE INDEX idx_geolocation_prefix
    ON geolocation(geolocation_zip_code_prefix);

COMMIT;
COPY customers
FROM 'C:/Olist_Project/olist_customers_dataset.csv'
WITH (FORMAT CSV, HEADER TRUE, ENCODING 'UTF8');

COPY geolocation
FROM 'C:/Olist_Project/olist_geolocation_dataset.csv'
WITH (FORMAT CSV, HEADER TRUE, ENCODING 'UTF8');

COPY products
FROM 'C:/Olist_Project/olist_products_dataset.csv'
WITH (FORMAT CSV, HEADER TRUE, ENCODING 'UTF8');

COPY sellers
FROM 'C:/Olist_Project/olist_sellers_dataset.csv'
WITH (FORMAT CSV, HEADER TRUE, ENCODING 'UTF8');

COPY category_translation
FROM 'C:/Olist_Project/product_category_name_translation.csv'
WITH (FORMAT CSV, HEADER TRUE, ENCODING 'UTF8');

COPY orders
FROM 'C:/Olist_Project/olist_orders_dataset.csv'
WITH (FORMAT CSV, HEADER TRUE, ENCODING 'UTF8');

COPY order_items
FROM 'C:/Olist_Project/olist_order_items_dataset.csv'
WITH (FORMAT CSV, HEADER TRUE, ENCODING 'UTF8');

COPY order_payments
FROM 'C:/Olist_Project/olist_order_payments_dataset.csv'
WITH (FORMAT CSV, HEADER TRUE, ENCODING 'UTF8');

COPY order_reviews
FROM 'C:/Olist_Project/olist_order_reviews_dataset.csv'
WITH (FORMAT CSV, HEADER TRUE, ENCODING 'UTF8');

ANALYZE;
SELECT 'customers' AS table_name, COUNT(*) AS row_count FROM customers
UNION ALL SELECT 'geolocation', COUNT(*) FROM geolocation
UNION ALL SELECT 'order_items', COUNT(*) FROM order_items
UNION ALL SELECT 'order_payments', COUNT(*) FROM order_payments
UNION ALL SELECT 'order_reviews', COUNT(*) FROM order_reviews
UNION ALL SELECT 'orders', COUNT(*) FROM orders
UNION ALL SELECT 'products', COUNT(*) FROM products
UNION ALL SELECT 'sellers', COUNT(*) FROM sellers
UNION ALL SELECT 'category_translation', COUNT(*) FROM category_translation
ORDER BY table_name;

-- Duplicate primary-key candidates.
SELECT customer_id, COUNT(*)
FROM customers
GROUP BY customer_id
HAVING COUNT(*) > 1;

SELECT order_id, COUNT(*)
FROM orders
GROUP BY order_id
HAVING COUNT(*) > 1;

SELECT order_id, order_item_id, COUNT(*)
FROM order_items
GROUP BY order_id, order_item_id
HAVING COUNT(*) > 1;

SELECT order_id, payment_sequential, COUNT(*)
FROM order_payments
GROUP BY order_id, payment_sequential
HAVING COUNT(*) > 1;

-- Check whether review_id is duplicated.
SELECT review_id, COUNT(*) AS occurrences
FROM order_reviews
GROUP BY review_id
HAVING COUNT(*) > 1
ORDER BY occurrences DESC;

-- Missing values in important fields.
SELECT
    COUNT(*) FILTER (WHERE order_purchase_timestamp IS NULL)
        AS missing_purchase_dates,
    COUNT(*) FILTER (WHERE order_delivered_customer_date IS NULL)
        AS missing_delivery_dates,
    COUNT(*) FILTER (WHERE order_estimated_delivery_date IS NULL)
        AS missing_estimated_dates
FROM orders;

SELECT
    COUNT(*) FILTER (WHERE product_category_name IS NULL)
        AS products_without_category,
    COUNT(*) FILTER (WHERE product_weight_g IS NULL)
        AS products_without_weight
FROM products;

-- Untranslated product categories.
SELECT DISTINCT p.product_category_name
FROM products AS p
LEFT JOIN category_translation AS ct
    ON ct.product_category_name = p.product_category_name
WHERE p.product_category_name IS NOT NULL
  AND ct.product_category_name IS NULL
ORDER BY p.product_category_name;

-- Orphan checks; each result should be zero after valid FK-controlled import.
SELECT COUNT(*) AS orphan_orders
FROM orders AS o
LEFT JOIN customers AS c ON c.customer_id = o.customer_id
WHERE c.customer_id IS NULL;

SELECT COUNT(*) AS orphan_item_orders
FROM order_items AS oi
LEFT JOIN orders AS o ON o.order_id = oi.order_id
WHERE o.order_id IS NULL;

SELECT COUNT(*) AS orphan_item_products
FROM order_items AS oi
LEFT JOIN products AS p ON p.product_id = oi.product_id
WHERE p.product_id IS NULL;

-- Invalid amounts or scores.
SELECT COUNT(*) AS invalid_item_amounts
FROM order_items
WHERE price < 0 OR freight_value < 0;

SELECT COUNT(*) AS invalid_review_scores
FROM order_reviews
WHERE review_score NOT BETWEEN 1 AND 5;

-- Status distribution.
SELECT order_status, COUNT(*) AS order_count
FROM orders
GROUP BY order_status
ORDER BY order_count DESC;

-- Geolocation prefixes are intentionally non-unique.
SELECT
    COUNT(*) AS geolocation_rows,
    COUNT(DISTINCT geolocation_zip_code_prefix) AS distinct_prefixes
FROM geolocation;
SELECT COUNT(DISTINCT order_id) AS total_orders
FROM orders;

-- 2. Total customer records and unique customer identities.
SELECT
    COUNT(*) AS customer_records,
    COUNT(DISTINCT customer_unique_id) AS unique_customers
FROM customers;

-- 3. Order count by recorded status.
SELECT
    order_status,
    COUNT(DISTINCT order_id) AS order_count
FROM orders
GROUP BY order_status
ORDER BY order_count DESC;

-- 4. Total product sales, excluding freight.
SELECT ROUND(SUM(price), 2) AS total_product_sales_brl
FROM order_items;

-- 5. Total freight value.
SELECT ROUND(SUM(freight_value), 2) AS total_freight_brl
FROM order_items;

-- 6. Top 10 English product categories by item sales.
SELECT
    COALESCE(
        ct.product_category_name_english,
        p.product_category_name,
        'Uncategorised'
    ) AS category,
    ROUND(SUM(oi.price), 2) AS product_sales_brl
FROM order_items AS oi
JOIN products AS p
    ON p.product_id = oi.product_id
LEFT JOIN category_translation AS ct
    ON ct.product_category_name = p.product_category_name
GROUP BY 1
ORDER BY product_sales_brl DESC
LIMIT 10;

-- 7. Monthly order count.
SELECT
    DATE_TRUNC('month', order_purchase_timestamp)::date AS order_month,
    COUNT(DISTINCT order_id) AS order_count
FROM orders
WHERE order_purchase_timestamp IS NOT NULL
GROUP BY 1
ORDER BY 1;

-- 8. Most frequently used payment type.
-- Both payment-row and distinct-order counts are shown explicitly.
SELECT
    payment_type,
    COUNT(*) AS payment_row_count,
    COUNT(DISTINCT order_id) AS paid_order_count
FROM order_payments
GROUP BY payment_type
ORDER BY paid_order_count DESC, payment_row_count DESC
LIMIT 1;

-- 9. Recorded payment value by payment type.
SELECT
    payment_type,
    ROUND(SUM(payment_value), 2) AS payment_value_brl
FROM order_payments
GROUP BY payment_type
ORDER BY payment_value_brl DESC;

-- 10. Average review score by product category.
-- Each category/order pair is counted once to avoid weighting an order
-- repeatedly when it contains multiple items in the same category.
WITH order_category AS (
    SELECT DISTINCT
        oi.order_id,
        COALESCE(
            ct.product_category_name_english,
            p.product_category_name,
            'Uncategorised'
        ) AS category
    FROM order_items AS oi
    JOIN products AS p
        ON p.product_id = oi.product_id
    LEFT JOIN category_translation AS ct
        ON ct.product_category_name = p.product_category_name
)
SELECT
    oc.category,
    ROUND(AVG(r.review_score)::numeric, 2) AS average_review_score,
    COUNT(*) AS category_review_records
FROM order_category AS oc
JOIN order_reviews AS r
    ON r.order_id = oc.order_id
GROUP BY oc.category
ORDER BY average_review_score DESC, category_review_records DESC;

-- 11. Customer identities with more than one distinct order.
SELECT
    c.customer_unique_id,
    COUNT(DISTINCT o.order_id) AS order_count
FROM customers AS c
JOIN orders AS o
    ON o.customer_id = c.customer_id
GROUP BY c.customer_unique_id
HAVING COUNT(DISTINCT o.order_id) > 1
ORDER BY order_count DESC, c.customer_unique_id;

-- 12. Average delivery time in decimal days for delivered orders.
SELECT ROUND(
    AVG(
        EXTRACT(
            EPOCH FROM (
                order_delivered_customer_date -
                order_purchase_timestamp
            )
        ) / 86400.0
    )::numeric,
    2
) AS average_delivery_days
FROM orders
WHERE order_delivered_customer_date IS NOT NULL
  AND order_purchase_timestamp IS NOT NULL
  AND order_status = 'delivered';

-- 13. Orders delivered after their estimated delivery timestamp.
SELECT COUNT(DISTINCT order_id) AS late_delivered_orders
FROM orders
WHERE order_delivered_customer_date IS NOT NULL
  AND order_estimated_delivery_date IS NOT NULL
  AND order_delivered_customer_date >
      order_estimated_delivery_date;

-- 14. Top 10 sellers by item sales.
SELECT
    s.seller_id,
    s.seller_city,
    s.seller_state,
    ROUND(SUM(oi.price), 2) AS item_sales_brl
FROM order_items AS oi
JOIN sellers AS s
    ON s.seller_id = oi.seller_id
GROUP BY s.seller_id, s.seller_city, s.seller_state
ORDER BY item_sales_brl DESC
LIMIT 10;

-- Additional: monthly product sales.
SELECT
    DATE_TRUNC('month', o.order_purchase_timestamp)::date AS sales_month,
    ROUND(SUM(oi.price), 2) AS product_sales_brl
FROM orders AS o
JOIN order_items AS oi
    ON oi.order_id = o.order_id
WHERE o.order_purchase_timestamp IS NOT NULL
GROUP BY 1
ORDER BY 1;

-- Additional: late-delivery percentage among orders with both dates.
SELECT
    COUNT(*) FILTER (
        WHERE order_delivered_customer_date >
              order_estimated_delivery_date
    ) AS late_orders,
    COUNT(*) AS delivered_orders_evaluated,
    ROUND(
        100.0 * COUNT(*) FILTER (
            WHERE order_delivered_customer_date >
                  order_estimated_delivery_date
        ) / NULLIF(COUNT(*), 0),
        2
    ) AS late_delivery_percentage
FROM orders
WHERE order_delivered_customer_date IS NOT NULL
  AND order_estimated_delivery_date IS NOT NULL;

-- Additional: repeat customer count and percentage.
WITH customer_orders AS (
    SELECT
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS order_count
    FROM customers AS c
    JOIN orders AS o
        ON o.customer_id = c.customer_id
    GROUP BY c.customer_unique_id
)
SELECT
    COUNT(*) FILTER (WHERE order_count > 1) AS repeat_customers,
    COUNT(*) AS purchasing_customers,
    ROUND(
        100.0 * COUNT(*) FILTER (WHERE order_count > 1)
        / NULLIF(COUNT(*), 0),
        2
    ) AS repeat_customer_percentage
FROM customer_orders;
CREATE OR REPLACE VIEW vw_order_details AS
SELECT
    o.order_id,
    o.customer_id,
    c.customer_unique_id,
    c.customer_city,
    c.customer_state,
    o.order_status,
    o.order_purchase_timestamp,
    o.order_delivered_customer_date,
    o.order_estimated_delivery_date,
    CASE
        WHEN o.order_delivered_customer_date IS NULL
          OR o.order_estimated_delivery_date IS NULL
            THEN NULL
        WHEN o.order_delivered_customer_date >
             o.order_estimated_delivery_date
            THEN 'Late'
        ELSE 'On Time'
    END AS delivery_status,
    CASE
        WHEN o.order_delivered_customer_date IS NOT NULL
         AND o.order_purchase_timestamp IS NOT NULL
        THEN EXTRACT(
            EPOCH FROM (
                o.order_delivered_customer_date -
                o.order_purchase_timestamp
            )
        ) / 86400.0
    END AS delivery_days
FROM orders AS o
JOIN customers AS c
    ON c.customer_id = o.customer_id;

CREATE OR REPLACE VIEW vw_item_sales AS
SELECT
    oi.order_id,
    oi.order_item_id,
    oi.product_id,
    oi.seller_id,
    oi.price,
    oi.freight_value,
    COALESCE(
        ct.product_category_name_english,
        p.product_category_name,
        'Uncategorised'
    ) AS product_category,
    o.order_purchase_timestamp,
    o.order_status,
    c.customer_unique_id,
    c.customer_city,
    c.customer_state
FROM order_items AS oi
JOIN orders AS o
    ON o.order_id = oi.order_id
JOIN customers AS c
    ON c.customer_id = o.customer_id
JOIN products AS p
    ON p.product_id = oi.product_id
LEFT JOIN category_translation AS ct
    ON ct.product_category_name = p.product_category_name;

CREATE OR REPLACE VIEW vw_payment_analysis AS
SELECT
    op.order_id,
    op.payment_sequential,
    op.payment_type,
    op.payment_installments,
    op.payment_value,
    o.order_purchase_timestamp,
    o.order_status,
    c.customer_state
FROM order_payments AS op
JOIN orders AS o
    ON o.order_id = op.order_id
JOIN customers AS c
    ON c.customer_id = o.customer_id;

CREATE OR REPLACE VIEW vw_review_analysis AS
SELECT
    r.review_id,
    r.order_id,
    r.review_score,
    r.review_creation_date,
    o.order_status,
    o.order_purchase_timestamp,
    c.customer_state,
    CASE
        WHEN o.order_delivered_customer_date IS NULL
          OR o.order_estimated_delivery_date IS NULL
            THEN NULL
        WHEN o.order_delivered_customer_date >
             o.order_estimated_delivery_date
            THEN 'Late'
        ELSE 'On Time'
    END AS delivery_status
FROM order_reviews AS r
JOIN orders AS o
    ON o.order_id = r.order_id
JOIN customers AS c
    ON c.customer_id = o.customer_id;

-- Optional one-row-per-prefix geolocation lookup.
CREATE OR REPLACE VIEW vw_geolocation_prefix AS
SELECT
    geolocation_zip_code_prefix,
    AVG(geolocation_lat) AS latitude,
    AVG(geolocation_lng) AS longitude,
    MODE() WITHIN GROUP (
        ORDER BY geolocation_city
    ) AS representative_city,
    MODE() WITHIN GROUP (
        ORDER BY geolocation_state
    ) AS representative_state
FROM geolocation
GROUP BY geolocation_zip_code_prefix;
