-- 1. Row counts for every raw table
SELECT 'orders' AS table_name, COUNT(*) AS row_count FROM raw.orders
UNION ALL SELECT 'order_items', COUNT(*) FROM raw.order_items
UNION ALL SELECT 'customers', COUNT(*) FROM raw.customers
UNION ALL SELECT 'products', COUNT(*) FROM raw.products
UNION ALL SELECT 'sellers', COUNT(*) FROM raw.sellers
UNION ALL SELECT 'order_payments', COUNT(*) FROM raw.order_payments
UNION ALL SELECT 'order_reviews', COUNT(*) FROM raw.order_reviews;

-- 2. Duplicate order_id values in orders (should return no rows)
SELECT order_id, COUNT(*) AS copies
FROM raw.orders
GROUP BY order_id
HAVING COUNT(*) > 1;

-- 3. Null counts in key columns of orders
SELECT
    COUNT(*) FILTER (WHERE order_id IS NULL)                        AS null_order_id,
    COUNT(*) FILTER (WHERE customer_id IS NULL)                     AS null_customer_id,
    COUNT(*) FILTER (WHERE order_purchase_timestamp IS NULL)        AS null_purchase_ts,
    COUNT(*) FILTER (WHERE order_delivered_customer_date IS NULL)   AS null_delivered_date
FROM raw.orders;

-- 4. Null counts in products and reviews
SELECT
    COUNT(*) FILTER (WHERE product_category_name IS NULL) AS null_category
FROM raw.products;

SELECT
    COUNT(*) FILTER (WHERE review_comment_message IS NULL) AS null_review_comment
FROM raw.order_reviews;