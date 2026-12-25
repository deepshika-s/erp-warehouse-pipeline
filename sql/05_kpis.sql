-- KPI layer: views that calculate the business metrics from the warehouse.

-- Base: one row per order, rolled up from the item-level fact table.
CREATE OR REPLACE VIEW warehouse.kpi_orders AS
SELECT
    order_id,
    MIN(customer_key)                   AS customer_key,
    MIN(order_purchase_timestamp)       AS purchased_at,
    MIN(order_delivered_customer_date)  AS delivered_at,
    MIN(order_estimated_delivery_date)  AS estimated_at,
    SUM(item_revenue)                   AS order_revenue
FROM warehouse.fact_order_items
GROUP BY order_id;

-- KPI 1: order-to-cash cycle time in days (delivered orders only)
CREATE OR REPLACE VIEW warehouse.kpi_cycle_time AS
SELECT
    order_id,
    ROUND((EXTRACT(EPOCH FROM (delivered_at - purchased_at)) / 86400.0)::numeric, 4) AS cycle_days
FROM warehouse.kpi_orders
WHERE delivered_at IS NOT NULL;

-- KPI 2: on-time flag per delivered order (delivered on or before the estimate)
CREATE OR REPLACE VIEW warehouse.kpi_on_time AS
SELECT
    order_id,
    (delivered_at <= estimated_at) AS is_on_time
FROM warehouse.kpi_orders
WHERE delivered_at IS NOT NULL;

-- KPI 3: revenue by customer state, ranked with a window function
CREATE OR REPLACE VIEW warehouse.kpi_revenue_by_state AS
SELECT
    c.customer_state,
    ROUND(SUM(f.item_revenue)::numeric, 4)          AS revenue,
    RANK() OVER (ORDER BY SUM(f.item_revenue) DESC) AS revenue_rank
FROM warehouse.fact_order_items f
JOIN warehouse.dim_customer c ON f.customer_key = c.customer_key
GROUP BY c.customer_state;

-- Headline numbers (run these after the views exist)
SELECT ROUND(AVG(cycle_days)::numeric, 4) AS avg_cycle_days,
       ROUND(MIN(cycle_days)::numeric, 4) AS min_cycle_days,
       ROUND(MAX(cycle_days)::numeric, 4) AS max_cycle_days
FROM warehouse.kpi_cycle_time;

SELECT ROUND(AVG(CASE WHEN is_on_time THEN 1.0 ELSE 0.0 END)::numeric, 4) AS on_time_rate
FROM warehouse.kpi_on_time;

SELECT * FROM warehouse.kpi_revenue_by_state ORDER BY revenue_rank LIMIT 5;