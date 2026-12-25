-- Detection checks on the raw SAP tables, run BEFORE staging fixes anything.
-- Each row is one error type and the number of rows it affects.

-- 1. Duplicate VBAP rows: rows beyond the first for each (VBELN, POSNR)
SELECT 'vbap_duplicate_rows' AS check_name,
       COUNT(*) - (SELECT COUNT(*) FROM (SELECT DISTINCT vbeln, posnr FROM sap.vbap) d) AS violations
FROM sap.vbap

UNION ALL
-- 2. Missing material number in sales order items
SELECT 'vbap_null_matnr', COUNT(*)
FROM sap.vbap
WHERE matnr IS NULL

UNION ALL
-- 3. Goods issue dated after the delivery date (impossible sequence)
SELECT 'likp_goods_issue_after_delivery', COUNT(*)
FROM sap.likp
WHERE TO_DATE(wadat_ist, 'YYYYMMDD') > TO_DATE(lfdat, 'YYYYMMDD')

UNION ALL
-- 4. Billing items pointing at a delivery that does not exist
SELECT 'vbrp_orphan_vgbel', COUNT(*)
FROM sap.vbrp p
WHERE NOT EXISTS (
    SELECT 1 FROM sap.likp l WHERE l.vbeln = p.vgbel
);