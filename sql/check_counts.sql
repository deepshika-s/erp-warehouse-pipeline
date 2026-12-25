--SELECT COUNT(*) FROM raw.orders;

--SELECT COUNT(DISTINCT order_id)
--FROM warehouse.fact_order_items
--WHERE delivered_date_key IS NULL;

SELECT COUNT(*)
FROM raw.orders o
WHERE o.order_delivered_customer_date IS NULL
  AND NOT EXISTS (
      SELECT 1 FROM raw.order_items i WHERE i.order_id = o.order_id
  );