import pandas as pd

orders = pd.read_csv("/Users/deepshikas/Downloads/erp-warehouse-pipeline/data/raw/olist_customers_dataset.csv")
print(orders.shape)
print(orders.head())