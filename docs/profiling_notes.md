# Profiling notes: raw Olist tables

## orders
- **One row represents:** one customer order
- **Primary key:** order_id
- **Key columns:** customer_id, order_status, order_purchase_timestamp, order_delivered_customer_date
- **Findings:** 99,441 rows. No duplicate order_id values. No nulls in order_id, customer_id, or order_purchase_timestamp. order_delivered_customer_date has 2,965 nulls, which are undelivered orders

## order_items
- **One row represents:** one item within an order
- **Primary key:** (order_id, order_item_id)
- **Key columns:** product_id, seller_id, price, freight_value
- **Findings:** 112,650 rows. Multiple items can belong to one order

## customers
- **One row represents:** one customer record
- **Primary key:** customer_id
- **Findings:** 99,441 rows, one per order, so each customer record matches one order

## products
- **One row represents:** one product
- **Primary key:** product_id
- **Findings:** 32,951 rows. 610 products have a null product_category_name. These will be mapped to "Unknown" in staging

## sellers
- **One row represents:** one seller
- **Primary key:** seller_id
- **Findings:** 3,095 rows

## order_payments
- **One row represents:** one payment record for an order
- **Primary key:** (order_id, payment_sequential)
- **Findings:** 103,886 rows. An order can have several payments, such as split payments

## order_reviews
- **One row represents:** one review
- **Primary key:** review_id
- **Findings:** 99,224 rows. 58,247 reviews have no comment message, which is expected

## Detection results (raw SAP tables, before staging)

| Error type | Detected by check | Count |
|---|---|---|
| Duplicate VBAP rows | vbap_duplicate_rows | 563 |
| Null MATNR in VBAP | vbap_null_matnr | 226|
| Goods issue after delivery (LIKP) | likp_goods_issue_after_delivery | 289 |
| Orphan VGBEL in VBRP | vbrp_orphan_vgbel | 220 |

Recorded before opening the answer key (/tmp/error_log.csv).

## Detection results (raw SAP tables, before staging)

| Error type | Detected by check | Count |
|---|---|---|
| Duplicate VBAP rows | vbap_duplicate_rows | 563 |
| Null MATNR in VBAP | vbap_null_matnr | 226 |
| Goods issue after delivery (LIKP) | likp_goods_issue_after_delivery | 289 |
| Orphan VGBEL in VBRP | vbrp_orphan_vgbel | 220 |

Recorded before opening the answer key (/tmp/error_log.csv).

**Result:** all four injected error types were detected by checks written before the answer key was opened. Counts match exactly (563, 226, 289, 220). Matching is by count; row-level matching is not yet verified.