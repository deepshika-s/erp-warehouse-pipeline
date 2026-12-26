-- Staging checks
SELECT COUNT(*) FROM staging.sales_orders;   -- expect 99441
SELECT COUNT(*) FROM staging.sales_items;    -- expect 112650
SELECT COUNT(*) FROM staging.materials;      -- expect 32951

-- Warehouse checks
SELECT COUNT(*) FROM warehouse.fact_order_items;  -- expect 112650
SELECT COUNT(*) FROM warehouse.dim_customer;      -- expect 99441