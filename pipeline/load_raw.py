from pathlib import Path

import pandas as pd
from sqlalchemy import create_engine, text

# Port 5433 matches docker-compose.yml
engine = create_engine("postgresql+psycopg2://etl:etl@localhost:5433/warehouse")
RAW_DIR = Path("data/raw")

with engine.begin() as conn:
    conn.execute(text("CREATE SCHEMA IF NOT EXISTS raw"))

for csv_path in sorted(RAW_DIR.glob("*.csv")):
    # olist_orders_dataset.csv -> orders
    table = csv_path.stem.replace("olist_", "").replace("_dataset", "")
    df = pd.read_csv(csv_path)
    df.to_sql(table, engine, schema="raw", if_exists="replace", index=False)
    print(f"{table}: {len(df):,} rows loaded")