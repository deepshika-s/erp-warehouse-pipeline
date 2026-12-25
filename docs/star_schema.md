# Star schema: ERP sales warehouse

## Grain
One row in `fact_order_items` = one item within one order.
Primary key: (order_id, order_item_id).

## Fact table: fact_order_items
| Column | Type | Description |
|---|---|---|
| order_id | text | Order identifier (degenerate dimension) |
| order_item_id | int | Item number within the order |
| customer_key | int | FK to dim_customer |
| product_key | int | FK to dim_product |
| seller_key | int | FK to dim_seller |
| purchase_date_key | int | FK to dim_date (purchase day) |
| delivered_date_key | int | FK to dim_date (delivery day, null if undelivered) |
| price | numeric | Item price |
| freight_value | numeric | Freight cost for the item |
| item_revenue | numeric | price + freight_value |
| order_purchase_timestamp | timestamp | Used for cycle time |
| order_delivered_customer_date | timestamp | Used for cycle time and on-time rate |
| order_estimated_delivery_date | timestamp | Used for on-time rate |

## Dimensions
- **dim_customer**: customer_key, customer_id, customer_city, customer_state
- **dim_product**: product_key, product_id, product_category_name_english, product dimensions
- **dim_seller**: seller_key, seller_id, seller_city, seller_state
- **dim_date**: date_key, full_date, year, month, quarter, weekday

## Diagram
           dim_customer
                |
dim_product -- fact_order_items -- dim_seller
                |
             dim_date

## KPI definitions

- **Order-to-cash cycle time (days):** order_delivered_customer_date minus order_purchase_timestamp, for delivered orders only.
  - **Result:** average 12.5587 days, min 0.5334, max 209.6286. The maximum is an outlier, so the average is the headline figure.
- **Revenue by region:** sum(item_revenue), grouped by the customer's state.
- **On-time delivery rate:** count of delivered orders where order_delivered_customer_date <= order_estimated_delivery_date, divided by the count of delivered orders.
  - **Result:** 0.9189 (about 91.9%).