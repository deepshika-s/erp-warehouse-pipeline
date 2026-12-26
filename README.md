# ERP-to-Warehouse ETL and KPI Pipeline (SAP SD-inspired)

An end-to-end data pipeline that takes SAP SD-style sales documents, cleans them through a staging layer, builds a star schema in PostgreSQL, and calculates business KPIs. Each stage has data-quality checks, and the pipeline includes a detection test for deliberately injected data errors.

## Architecture

```
Olist CSVs ─┐                          ┌─ staging ─┐        ┌─ warehouse ─┐      ┌─ KPIs ─┐
            ├─ generate_sap.py ─► sap ─┤           ├─ star ─┤  schema     ├─ views ─┤        │
            │   (SAP-style tables,     │           │ schema │             │        │        │
            │    injected errors)      │           │        │             │        │        │
            └─ load_raw.py ────► raw   │           │        │             │        │        │
                                       └───────────┘        └─────────────┘      └────────┘
```

Olist is the source of the business data. `generate_sap.py` rebuilds it as SAP SD documents (VBAK/VBAP sales orders, LIKP/LIPS deliveries, VBRK/VBRP billing, plus customer, material, and plant master data), then injects realistic errors. The staging layer reads those SAP tables.

## Pipeline steps

Run everything with:

```bash
docker compose up -d
python3 pipeline/run_pipeline.py
```

1. Generate SAP-style source tables, with injected errors
2. Load the raw Olist tables and the SAP tables into PostgreSQL
3. Build the staging layer from SAP (deduplication, null handling, date parsing)
4. Build the star schema and the KPI views
5. Run the data-quality checks

## Star schema

- **Fact:** `fact_order_items`, one row per order item
- **Dimensions:** `dim_customer`, `dim_product`, `dim_seller`, `dim_date`

See `docs/star_schema.md` for the full design and KPI definitions.

## KPIs

| KPI | Result |
|---|---|
| Order-to-cash cycle time | average 12.4968 days (min 0.0000, max 210.0000) |
| On-time delivery rate | 0.9323 |
| Revenue by state | top five: SP, RJ, MG, RS, PR |
Values are measured on the SAP-style pipeline. SAP dates have no time of day, so cycle times are whole days (the minimum is 0.0000 for same-day deliveries).

Each KPI is a SQL view in `sql/05_kpis.sql`, so the definitions and the code can't drift apart.

## Data-quality checks

- **Structural checks** (`sql/04_quality_checks.sql`): duplicate grain, null keys, orphan rows in each dimension, duplicate dimension keys, impossible dates, negative values, revenue consistency.
- **Detection checks** (`sql/06_detect_sap_errors.sql`): run on the raw SAP tables before staging, to test whether the pipeline can see the errors it was given.

## Detection test

The generator injects four error types into the SAP data. The detection checks were written and run before the answer key was opened, and the counts were recorded and committed first.

| Error type | Detected | Injected |
|---|---|---|
| Duplicate VBAP rows | 563 | 563 |
| Null MATNR in VBAP | 226 | 226 |
| Goods issue after delivery (LIKP) | 289 | 289 |
| Orphan VGBEL in VBRP | 220 | 220 |

Matching is by count. Row-level matching is not yet verified. Staging then fixes these errors, so the structural checks pass; see `docs/profiling_notes.md` for the reasoning.

## Repository layout

```
pipeline/   Python scripts: SAP generator, raw loader, pipeline runner
sql/        SQL: profiling, staging, warehouse, checks, KPIs, detection
docs/       Profiling notes, star schema design, KPI definitions
data/raw/   Source CSVs (not committed; see Setup)
```

## Setup

1. Download the Olist dataset from Kaggle (`olistbr/brazilian-ecommerce`) and unzip the CSVs into `data/raw/`.
2. Start PostgreSQL: `docker compose up -d` (port 5433).
3. Create a virtual environment and install dependencies:
   ```bash
   python3 -m venv .venv
   source .venv/bin/activate
   pip install pandas numpy sqlalchemy psycopg2-binary
   ```
4. Run the pipeline: `python3 pipeline/run_pipeline.py`.

## Tech stack

Python (pandas, NumPy, SQLAlchemy), PostgreSQL 16, SQL (CTEs, window functions, star schema), Docker, Git.

## What I'd do next

- Row-level detection matching (log the keys of injected errors, not only the counts)
- Airflow orchestration in place of the single script
- Automated tests run in CI (GitHub Actions)

![KPI results from the warehouse](images/kpi_result1.png)
![KPI results from the warehouse](images/kpi_result2.png)
![KPI results from the warehouse](images/kpi_result1.png)
![Pipeline results from the warehouse](images/pipeline_run_result.png)
