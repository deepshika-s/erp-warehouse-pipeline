-- Data-quality checks for the warehouse layer.
-- Every row shows a check name and its violation count. Expected: 0 unless noted.

-- 1. Grain: no duplicate order items in the fact table
SELECT 'fact_duplicate_grain' AS check_name, COUNT(*) AS violations
FROM (
    SELECT order_id, order_item_id
    FROM warehouse.fact_order_items
    GROUP BY order_id, order_item_id
    HAVING COUNT(*) > 1
) d

UNION ALL
-- 2. Null keys in the fact table
SELECT 'fact_null_keys', COUNT(*)
FROM warehouse.fact_order_items
WHERE order_id IS NULL
   OR order_item_id IS NULL
   OR customer_key IS NULL
   OR product_key IS NULL
   OR seller_key IS NULL
   OR purchase_date_key IS NULL

UNION ALL
-- 3. Referential integrity: every fact row points to a dimension row
SELECT 'fact_orphan_customer', COUNT(*)
FROM warehouse.fact_order_items f
LEFT JOIN warehouse.dim_customer c ON f.customer_key = c.customer_key
WHERE c.customer_key IS NULL

UNION ALL
SELECT 'fact_orphan_product', COUNT(*)
FROM warehouse.fact_order_items f
LEFT JOIN warehouse.dim_product p ON f.product_key = p.product_key
WHERE p.product_key IS NULL

UNION ALL
SELECT 'fact_orphan_seller', COUNT(*)
FROM warehouse.fact_order_items f
LEFT JOIN warehouse.dim_seller s ON f.seller_key = s.seller_key
WHERE s.seller_key IS NULL

UNION ALL
-- 4. Duplicate surrogate keys in each dimension
SELECT 'dim_customer_duplicate_key', COUNT(*)
FROM (SELECT customer_key FROM warehouse.dim_customer
      GROUP BY customer_key HAVING COUNT(*) > 1) d

UNION ALL
SELECT 'dim_product_duplicate_key', COUNT(*)
FROM (SELECT product_key FROM warehouse.dim_product
      GROUP BY product_key HAVING COUNT(*) > 1) d

UNION ALL
SELECT 'dim_seller_duplicate_key', COUNT(*)
FROM (SELECT seller_key FROM warehouse.dim_seller
      GROUP BY seller_key HAVING COUNT(*) > 1) d

UNION ALL
-- 5. Business rules
SELECT 'delivered_before_purchase', COUNT(*)
FROM warehouse.fact_order_items
WHERE order_delivered_customer_date < order_purchase_timestamp

UNION ALL
SELECT 'negative_price_or_freight', COUNT(*)
FROM warehouse.fact_order_items
WHERE price < 0 OR freight_value < 0

UNION ALL
SELECT 'revenue_mismatch', COUNT(*)
FROM warehouse.fact_order_items
WHERE item_revenue <> price + freight_value

UNION ALL
-- 6. Informational: undelivered orders. Expected: 2965
SELECT 'undelivered_items_info', COUNT(*)
FROM warehouse.fact_order_items
WHERE delivered_date_key IS NULL;