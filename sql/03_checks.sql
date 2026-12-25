-- Staging checks
SELECT COUNT(*) FROM staging.orders;       -- expect 99441
SELECT COUNT(*) FROM staging.order_items;  -- expect 112650
SELECT COUNT(*) FROM staging.products;     -- expect 32951

-- Warehouse checks
SELECT COUNT(*) FROM warehouse.fact_order_items;  -- expect 112650
SELECT COUNT(*) FROM warehouse.dim_customer;      -- expect 99441