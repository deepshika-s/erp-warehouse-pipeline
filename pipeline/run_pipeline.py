"""Run the full pipeline in order:

1. Generate the SAP SD-style source tables (with injected errors)
2. Load the raw Olist tables and the SAP tables into PostgreSQL
3. Build the staging layer from SAP
4. Build the warehouse star schema and the KPI views
5. Run the data-quality checks and print the results

Run from the project root:  python3 pipeline/run_pipeline.py
"""
import subprocess
import sys
from pathlib import Path

import pandas as pd
from sqlalchemy import create_engine, text

ROOT = Path(__file__).resolve().parent.parent
PIPELINE = ROOT / "pipeline"
SQL = ROOT / "sql"
SAP_DIR = ROOT / "data" / "raw" / "sap"

engine = create_engine("postgresql+psycopg2://etl:etl@localhost:5433/warehouse")


def step(title):
    print(f"\n=== {title} ===")


def run_python(script):
    subprocess.run([sys.executable, str(PIPELINE / script)], check=True, cwd=ROOT)


def run_sql_file(name):
    with engine.begin() as conn:
        conn.exec_driver_sql((SQL / name).read_text())
    print(f"ran sql/{name}")


def load_sap_sources():
    with engine.begin() as conn:
        conn.execute(text("CREATE SCHEMA IF NOT EXISTS sap"))
    for csv_path in sorted(SAP_DIR.glob("*.csv")):
        if csv_path.name == "error_log.csv":
            continue  # the answer key stays out of the pipeline
        # Read everything as text: SAP keys have leading zeros and dates are YYYYMMDD
        df = pd.read_csv(csv_path, dtype=str)
        df.columns = df.columns.str.lower()
        df.to_sql(csv_path.stem, engine, schema="sap", if_exists="replace", index=False)
        print(f"sap.{csv_path.stem}: {len(df):,} rows")


def run_checks():
    checks = pd.read_sql((SQL / "04_quality_checks.sql").read_text(), engine)
    print(checks.to_string(index=False))


def main():
    step("1. Generate SAP-style source tables")
    run_python("generate_sap.py")

    step("2. Load raw Olist tables and SAP tables")
    run_python("load_raw.py")
    load_sap_sources()

    step("3. Staging layer (from SAP)")
    run_sql_file("01_staging.sql")

    step("4. Warehouse star schema and KPI views")
    run_sql_file("02_warehouse.sql")
    run_sql_file("05_kpis.sql")

    step("5. Data-quality checks")
    run_checks()


if __name__ == "__main__":
    main()