-- E-COMMERCE BUSINESS INTELLIGENCE PROJECT
-- Database: ecommerce_analytics

-- TASK 1: Total Orders
SELECT COUNT(*) AS total_orders
FROM orders;

-- TASK 2: Total Customer Records and Unique Customers
SELECT
    COUNT(*) AS total_customer_records,
    COUNT(DISTINCT customer_unique_id) AS unique_customers
FROM customers;

-- TASK 3: Orders by Order Status
SELECT
    order_status,
    COUNT(*) AS total_orders
FROM orders
GROUP BY order_status
ORDER BY total_orders DESC;

-- TASK 4: Total Product Sales
SELECT SUM(price) AS total_product_sales
FROM order_items;

-- TASK 5: Total Freight
SELECT SUM(freight_value) AS total_freight
FROM order_items;

-- TASK 6: Top 10 Categories by Sales
SELECT
    COALESCE(ct.product_category_name_english, p.product_category_name) AS category,
    SUM(oi.price) AS total_sales
FROM order_items oi
JOIN products p ON oi.product_id = p.product_id
LEFT JOIN category_translation ct
ON p.product_category_name = ct.product_category_name
GROUP BY 1
ORDER BY total_sales DESC
LIMIT 10;

-- TASK 7: Monthly Order Count
SELECT
    DATE_TRUNC('month', order_purchase_timestamp)::date AS month,
    COUNT(*) AS total_orders
FROM orders
GROUP BY 1
ORDER BY 1;

-- TASK 8: Most Frequent Payment Type
SELECT
    payment_type,
    COUNT(*) AS payment_count
FROM order_payments
GROUP BY payment_type
ORDER BY payment_count DESC;

-- TASK 9: Payment Value by Payment Type
SELECT
    payment_type,
    SUM(payment_value) AS total_payment_value
FROM order_payments
GROUP BY payment_type
ORDER BY total_payment_value DESC;

-- TASK 10: Average Review Score by Product Category
SELECT
    COALESCE(ct.product_category_name_english, p.product_category_name) AS category,
    ROUND(AVG(r.review_score)::numeric, 2) AS average_review_score
FROM order_reviews r
JOIN order_items oi ON r.order_id = oi.order_id
JOIN products p ON oi.product_id = p.product_id
LEFT JOIN category_translation ct
ON p.product_category_name = ct.product_category_name
GROUP BY 1
ORDER BY average_review_score DESC;

-- TASK 11: Repeat Customers
SELECT COUNT(*) AS repeat_customers
FROM (
    SELECT c.customer_unique_id
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    GROUP BY c.customer_unique_id
    HAVING COUNT(DISTINCT o.order_id) > 1
) x;

-- TASK 12: Average Delivery Time in Days
SELECT
    ROUND(AVG(EXTRACT(EPOCH FROM (
        order_delivered_customer_date - order_purchase_timestamp
    )) / 86400)::numeric, 2) AS avg_delivery_days
FROM orders
WHERE order_status = 'delivered'
AND order_delivered_customer_date IS NOT NULL;

-- TASK 13: Late Delivered Orders
SELECT COUNT(*) AS late_delivered_orders
FROM orders
WHERE order_status = 'delivered'
AND order_delivered_customer_date IS NOT NULL
AND order_estimated_delivery_date IS NOT NULL
AND order_delivered_customer_date > order_estimated_delivery_date;

-- TASK 14: Top 10 Sellers by Sales
SELECT
    s.seller_id,
    SUM(oi.price) AS total_item_sales
FROM sellers s
JOIN order_items oi ON s.seller_id = oi.seller_id
GROUP BY s.seller_id
ORDER BY total_item_sales DESC
LIMIT 10;