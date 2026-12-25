CREATE SCHEMA IF NOT EXISTS warehouse;

-- Dimension: customer
DROP TABLE IF EXISTS warehouse.dim_customer CASCADE;
CREATE TABLE warehouse.dim_customer AS
SELECT
    ROW_NUMBER() OVER (ORDER BY customer_id) AS customer_key,
    customer_id,
    customer_city,
    customer_state
FROM raw.customers;

-- Dimension: product
DROP TABLE IF EXISTS warehouse.dim_product CASCADE;
CREATE TABLE warehouse.dim_product AS
SELECT
    ROW_NUMBER() OVER (ORDER BY product_id) AS product_key,
    product_id,
    product_category_name_english
FROM staging.products;

-- Dimension: seller
DROP TABLE IF EXISTS warehouse.dim_seller CASCADE;
CREATE TABLE warehouse.dim_seller AS
SELECT
    ROW_NUMBER() OVER (ORDER BY seller_id) AS seller_key,
    seller_id,
    seller_city,
    seller_state
FROM raw.sellers;

-- Dimension: date (one row per day in the data range)
DROP TABLE IF EXISTS warehouse.dim_date CASCADE;
CREATE TABLE warehouse.dim_date AS
SELECT
    TO_CHAR(d, 'YYYYMMDD')::int AS date_key,
    d::date                     AS full_date,
    EXTRACT(YEAR FROM d)::int   AS year,
    EXTRACT(MONTH FROM d)::int  AS month,
    EXTRACT(QUARTER FROM d)::int AS quarter,
    TO_CHAR(d, 'Day')           AS weekday
FROM GENERATE_SERIES('2016-01-01'::date, '2018-12-31'::date, '1 day') AS d;

-- Fact: one row per order item
DROP TABLE IF EXISTS warehouse.fact_order_items CASCADE;
CREATE TABLE warehouse.fact_order_items AS
SELECT
    i.order_id,
    i.order_item_id,
    c.customer_key,
    p.product_key,
    s.seller_key,
    TO_CHAR(o.order_purchase_timestamp, 'YYYYMMDD')::int          AS purchase_date_key,
    TO_CHAR(o.order_delivered_customer_date, 'YYYYMMDD')::int     AS delivered_date_key,
    i.price,
    i.freight_value,
    i.item_revenue,
    o.order_purchase_timestamp,
    o.order_delivered_customer_date,
    o.order_estimated_delivery_date
FROM staging.order_items i
JOIN staging.orders o        ON i.order_id = o.order_id
JOIN raw.customers rc        ON o.customer_id = rc.customer_id
JOIN warehouse.dim_customer c ON rc.customer_id = c.customer_id
JOIN warehouse.dim_product p  ON i.product_id = p.product_id
JOIN warehouse.dim_seller s   ON i.seller_id = s.seller_id;