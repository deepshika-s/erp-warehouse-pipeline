CREATE SCHEMA IF NOT EXISTS staging;

-- Sales order headers: one row per document number
DROP TABLE IF EXISTS staging.sales_orders CASCADE;
CREATE TABLE staging.sales_orders AS
SELECT DISTINCT ON (vbeln)
    vbeln                            AS order_id,
    kunnr                            AS customer_id,
    TO_DATE(erdat, 'YYYYMMDD')       AS purchase_date,
    TO_DATE(vdatu, 'YYYYMMDD')       AS estimated_delivery_date,
    gbstk                            AS overall_status
FROM sap.vbak
ORDER BY vbeln;

-- Sales order items: removes duplicate rows, and prefers the row with a material number
DROP TABLE IF EXISTS staging.sales_items CASCADE;
CREATE TABLE staging.sales_items AS
SELECT DISTINCT ON (vbeln, posnr)
    vbeln                            AS order_id,
    posnr::int / 10                  AS order_item_id,
    COALESCE(matnr, 'UNKNOWN')       AS material_id,
    werks                            AS plant_id,
    netwr::numeric                   AS price,
    fracht::numeric                  AS freight_value,
    netwr::numeric + fracht::numeric AS item_revenue
FROM sap.vbap
ORDER BY vbeln, posnr, (matnr IS NULL);

-- Deliveries at item level, linked back to the sales order item (VGBEL/VGPOS)
DROP TABLE IF EXISTS staging.deliveries CASCADE;
CREATE TABLE staging.deliveries AS
SELECT
    l.vgbel                          AS order_id,
    l.vgpos::int / 10                AS order_item_id,
    l.vbeln                          AS delivery_id,
    TO_DATE(h.wadat_ist, 'YYYYMMDD') AS goods_issue_date,
    TO_DATE(h.lfdat, 'YYYYMMDD')     AS delivered_date
FROM sap.lips l
JOIN sap.likp h ON l.vbeln = h.vbeln;

-- Materials, with category from the product hierarchy
DROP TABLE IF EXISTS staging.materials CASCADE;
CREATE TABLE staging.materials AS
SELECT matnr AS material_id, COALESCE(prdha, 'Unknown') AS category
FROM sap.mara;