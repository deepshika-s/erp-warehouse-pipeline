CREATE SCHEMA IF NOT EXISTS staging;

DROP TABLE IF EXISTS staging.orders CASCADE;
CREATE TABLE staging.orders AS
SELECT DISTINCT ON (order_id)
    order_id,
    customer_id,
    order_status,
    order_purchase_timestamp::timestamp           AS order_purchase_timestamp,
    order_delivered_customer_date::timestamp      AS order_delivered_customer_date,
    order_estimated_delivery_date::timestamp      AS order_estimated_delivery_date
FROM raw.orders
ORDER BY order_id;

DROP TABLE IF EXISTS staging.order_items CASCADE;
CREATE TABLE staging.order_items AS
SELECT
    order_id,
    order_item_id,
    product_id,
    seller_id,
    price,
    freight_value,
    price + freight_value AS item_revenue
FROM raw.order_items
WHERE price IS NOT NULL;

DROP TABLE IF EXISTS staging.products CASCADE;
CREATE TABLE staging.products AS
SELECT
    p.product_id,
    COALESCE(t.product_category_name_english, 'Unknown') AS product_category_name_english
FROM raw.products p
LEFT JOIN raw.product_category_name_translation t
    ON p.product_category_name = t.product_category_name;