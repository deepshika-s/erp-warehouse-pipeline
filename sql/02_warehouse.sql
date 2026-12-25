CREATE SCHEMA IF NOT EXISTS warehouse;

DROP TABLE IF EXISTS warehouse.dim_customer CASCADE;
CREATE TABLE warehouse.dim_customer AS
SELECT ROW_NUMBER() OVER (ORDER BY kunnr) AS customer_key,
       kunnr AS customer_id,
       ort01 AS customer_city,
       regio AS customer_state
FROM sap.kna1;

-- The extra UNKNOWN row catches items whose material number was missing
DROP TABLE IF EXISTS warehouse.dim_product CASCADE;
CREATE TABLE warehouse.dim_product AS
SELECT ROW_NUMBER() OVER (ORDER BY product_id) AS product_key,
       product_id,
       product_category_name_english
FROM (
    SELECT material_id AS product_id, category AS product_category_name_english
    FROM staging.materials
    UNION ALL
    SELECT 'UNKNOWN', 'Unknown'
) m;

DROP TABLE IF EXISTS warehouse.dim_seller CASCADE;
CREATE TABLE warehouse.dim_seller AS
SELECT ROW_NUMBER() OVER (ORDER BY werks) AS seller_key,
       werks AS seller_id,
       ort01 AS seller_city,
       regio AS seller_state
FROM sap.t001w;

DROP TABLE IF EXISTS warehouse.dim_date CASCADE;
CREATE TABLE warehouse.dim_date AS
SELECT
    TO_CHAR(d, 'YYYYMMDD')::int  AS date_key,
    d::date                      AS full_date,
    EXTRACT(YEAR FROM d)::int    AS year,
    EXTRACT(MONTH FROM d)::int   AS month,
    EXTRACT(QUARTER FROM d)::int AS quarter,
    TO_CHAR(d, 'Day')            AS weekday
FROM GENERATE_SERIES('2016-01-01'::date, '2018-12-31'::date, '1 day') AS d;

-- Fact: one row per sales order item. Left join keeps undelivered items.
DROP TABLE IF EXISTS warehouse.fact_order_items CASCADE;
CREATE TABLE warehouse.fact_order_items AS
SELECT
    i.order_id,
    i.order_item_id,
    c.customer_key,
    p.product_key,
    s.seller_key,
    TO_CHAR(o.purchase_date, 'YYYYMMDD')::int       AS purchase_date_key,
    TO_CHAR(d.delivered_date, 'YYYYMMDD')::int      AS delivered_date_key,
    i.price,
    i.freight_value,
    i.item_revenue,
    o.purchase_date::timestamp                      AS order_purchase_timestamp,
    d.delivered_date::timestamp                     AS order_delivered_customer_date,
    o.estimated_delivery_date::timestamp            AS order_estimated_delivery_date
FROM staging.sales_items i
JOIN staging.sales_orders o       ON i.order_id = o.order_id
JOIN warehouse.dim_customer c     ON o.customer_id = c.customer_id
JOIN warehouse.dim_product p      ON i.material_id = p.product_id
JOIN warehouse.dim_seller s       ON i.plant_id = s.seller_id
LEFT JOIN staging.deliveries d    ON i.order_id = d.order_id
                                 AND i.order_item_id = d.order_item_id;