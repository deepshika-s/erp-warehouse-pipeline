"""Generate SAP SD-style tables from the Olist data, with deliberate errors.

Writes CSVs to data/raw/sap/ and an error log listing every injected error.
"""
from pathlib import Path

import numpy as np
import pandas as pd

RAW = Path("data/raw")
OUT = Path("data/raw/sap")
OUT.mkdir(parents=True, exist_ok=True)
rng = np.random.default_rng(42)  # fixed seed: the same errors appear on every run

DATE_FMT = "%Y%m%d"  # SAP stores dates as YYYYMMDD strings

# --- Read the Olist source -------------------------------------------------
orders = pd.read_csv(
    RAW / "olist_orders_dataset.csv",
    parse_dates=[
        "order_purchase_timestamp",
        "order_delivered_customer_date",
        "order_estimated_delivery_date",
    ],
)
items = pd.read_csv(RAW / "olist_order_items_dataset.csv")
customers = pd.read_csv(RAW / "olist_customers_dataset.csv")
products = pd.read_csv(RAW / "olist_products_dataset.csv")

# --- SAP-style document numbers (number ranges, as in a real system) -------
so_map = {oid: 4500000000 + i for i, oid in enumerate(orders["order_id"])}
cust_map = {cid: 1000000000 + i for i, cid in enumerate(customers["customer_id"])}
mat_map = {pid: str(i).zfill(18) for i, pid in enumerate(products["product_id"], start=1)}

delivered = orders[
    (orders["order_status"] == "delivered")
    & orders["order_delivered_customer_date"].notna()
].copy()
dl_map = {oid: 8000000000 + i for i, oid in enumerate(delivered["order_id"])}
bill_map = {oid: 9000000000 + i for i, oid in enumerate(delivered["order_id"])}

items["posnr"] = items["order_item_id"].mul(10).astype(str).str.zfill(6)
items["material"] = items["product_id"].map(mat_map)
items["total"] = items["price"] + items["freight_value"]
delivered_items = items[items["order_id"].isin(delivered["order_id"])].copy()

# --- Clean SAP-style tables -------------------------------------------------
vbak = pd.DataFrame({
    "VBELN": orders["order_id"].map(so_map),
    "ERDAT": orders["order_purchase_timestamp"].dt.strftime(DATE_FMT),
    "VDATU": orders["order_estimated_delivery_date"].dt.strftime(DATE_FMT),
    "KUNNR": orders["customer_id"].map(cust_map),
    "AUART": "TA",  # standard sales order
    "WAERK": "BRL",
    "GBSTK": np.where(orders["order_status"] == "delivered", "C", "A"),  # C = completed, A = open
})

vbap = pd.DataFrame({
    "VBELN": items["order_id"].map(so_map),
    "POSNR": items["posnr"],
    "MATNR": items["material"],
    "KWMENG": 1,
    "VRKME": "ST",
    "NETWR": items["price"],
    "FRACHT": items["freight_value"],
    "WAERK": "BRL",
    "WERKS": items["seller_id"],  # plant = seller
})

# Goods issue happens 1 to 3 days after purchase, never after delivery
gap_days = (delivered["order_delivered_customer_date"] - delivered["order_purchase_timestamp"]).dt.days
ship_lag = np.minimum(rng.integers(1, 4, len(delivered)), np.maximum(gap_days.values, 0))
goods_issue = delivered["order_purchase_timestamp"] + pd.to_timedelta(ship_lag, unit="D")

likp = pd.DataFrame({
    "VBELN": delivered["order_id"].map(dl_map),
    "WADAT_IST": goods_issue.dt.strftime(DATE_FMT),
    "LFDAT": delivered["order_delivered_customer_date"].dt.strftime(DATE_FMT),
})

lips = pd.DataFrame({
    "VBELN": delivered_items["order_id"].map(dl_map),
    "POSNR": delivered_items["posnr"],
    "VGBEL": delivered_items["order_id"].map(so_map),  # reference to the sales order
    "VGPOS": delivered_items["posnr"],
    "MATNR": delivered_items["material"],
    "LFIMG": 1,
})

order_totals = items.groupby("order_id")["total"].sum().round(2)
vbrk = pd.DataFrame({
    "VBELN": delivered["order_id"].map(bill_map),
    "FKDAT": delivered["order_delivered_customer_date"].dt.strftime(DATE_FMT),
    "KUNRG": delivered["customer_id"].map(cust_map),
    "NETWR": delivered["order_id"].map(order_totals),
    "WAERK": "BRL",
})

vbrp = pd.DataFrame({
    "VBELN": delivered_items["order_id"].map(bill_map),
    "POSNR": delivered_items["posnr"],
    "VGBEL": delivered_items["order_id"].map(dl_map),  # reference to the delivery
    "VGPOS": delivered_items["posnr"],
    "MATNR": delivered_items["material"],
    "FKIMG": 1,
    "NETWR": delivered_items["total"].round(2),
})

# --- Deliberate errors (logged so you can test your checks) ----------------
log = []

# 1. Duplicate item rows in VBAP (about 0.5%)
dups = vbap.sample(frac=0.005, random_state=1)
vbap = pd.concat([vbap, dups], ignore_index=True)
log.append(("VBAP", "duplicate rows", len(dups)))

# 2. Missing material numbers in VBAP (about 0.2%)
idx = vbap.sample(frac=0.002, random_state=2).index
vbap.loc[idx, "MATNR"] = None
log.append(("VBAP", "null MATNR", len(idx)))

# 3. Goods issued two days after delivery in LIKP (about 0.3%): impossible sequence
idx = likp.sample(frac=0.003, random_state=3).index
likp.loc[idx, "WADAT_IST"] = (
    pd.to_datetime(likp.loc[idx, "LFDAT"], format=DATE_FMT) + pd.Timedelta(days=2)
).dt.strftime(DATE_FMT)
log.append(("LIKP", "WADAT_IST after LFDAT", len(idx)))

# 4. Billing items pointing at a delivery that does not exist (about 0.2%)
idx = vbrp.sample(frac=0.002, random_state=4).index
vbrp.loc[idx, "VGBEL"] = 9999999999
log.append(("VBRP", "orphan VGBEL", len(idx)))

# --- Master data -------------------------------------------------------------
translation = pd.read_csv(RAW / "product_category_name_translation.csv")
sellers = pd.read_csv(RAW / "olist_sellers_dataset.csv")

kna1 = pd.DataFrame({  # customer master
    "KUNNR": customers["customer_id"].map(cust_map),
    "ORT01": customers["customer_city"],
    "REGIO": customers["customer_state"],
    "LAND1": "BR",
})

prod = products.merge(translation, on="product_category_name", how="left")
mara = pd.DataFrame({  # material master; PRDHA = product hierarchy, used as category
    "MATNR": prod["product_id"].map(mat_map),
    "PRDHA": prod["product_category_name_english"].fillna("Unknown"),
})

t001w = pd.DataFrame({  # plant master (plants stand in for sellers)
    "WERKS": sellers["seller_id"],
    "ORT01": sellers["seller_city"],
    "REGIO": sellers["seller_state"],
})

# --- Write output -----------------------------------------------------------
tables = {
    "VBAK": vbak, "VBAP": vbap, "LIKP": likp, "LIPS": lips,
    "VBRK": vbrk, "VBRP": vbrp, "KNA1": kna1, "MARA": mara, "T001W": t001w,
}
for name, df in tables.items():
    df.to_csv(OUT / f"{name.lower()}.csv", index=False)
    print(f"{name}: {len(df):,} rows")

pd.DataFrame(log, columns=["table", "error", "rows_affected"]).to_csv(
    OUT / "error_log.csv", index=False
)
print("Injected errors written to data/raw/sap/error_log.csv")