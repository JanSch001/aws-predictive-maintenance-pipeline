# aws-predictive-maintenance-pipeline

# Predictive Maintenance Pipeline on AWS

A batch data pipeline on AWS. It loads daily machine data into a data lake, models it with dbt on Athena, and checks data quality with automated tests. A dashboard and anomaly detection are planned.

This is a portfolio project. The goal is to show a complete data engineering workflow: ingestion, storage, transformation, testing and (later) automation.

## Architecture

```
Source bucket (daily CSV files)
        |
Lambda "pdm-ingest-day"  <-- SSM parameter: last loaded day
        |
S3 data lake: raw/  (CSV, partitioned by date)
        |
Glue Data Catalog (pdm_raw)  -->  Athena (workgroup "pdm")
        |
dbt:  staging (pdm_staging)  -->  marts (pdm_marts)
        |                          Parquet files in S3 curated/
Dashboard (planned)
```

## Data

The project uses a public predictive maintenance dataset (not stored in this repo).

| Table | Content |
|---|---|
| telemetry | Hourly sensor values per machine: voltage, rotation, pressure, vibration |
| errors | Error events per machine (error1 to error5) |
| maint | Maintenance events per machine and component (comp1 to comp4) |
| failures | Component failures per machine (comp1 to comp4) |
| machines | 100 machines with model and age |

## Daily load

The pipeline simulates a daily feed. A parameter in SSM Parameter Store holds the last loaded day. Each run of the Lambda function loads the next day from the source bucket into `raw/` and moves the parameter forward. Data up to 2015-11-30 was loaded as a backfill, and the Lambda continues from 2015-12-01.

The load is idempotent: running the same day twice does not create duplicates. See `docs/design_decisions.md` for details and known limits.

## Data model

The pipeline has three layers:

- **Raw:** source files as delivered, stored unchanged in S3
- **Staging:** one model per source table, with clean column names and data types
- **Marts:** tables for analysis and the dashboard

`mart_machine_day` has one row per machine and day. It combines daily sensor aggregates (average and maximum), machine data (model, age), and daily counts of errors, maintenance events and failures.

![dbt lineage graph](docs/images/dbt_lineage.png)

### Data quality

dbt tests run on every model. They check that keys and timestamps are not empty, that every machine exists in the machine list, and that error and component codes only contain expected values.

## Tech stack

- **AWS:** S3, Lambda, SSM Parameter Store, IAM Identity Center, Glue Data Catalog, Athena
- **Infrastructure as code:** Terraform with remote state in S3
- **Transformation and tests:** dbt Core with the dbt-athena adapter
- **Languages:** SQL, Python, HCL

## Security and cost

- No secrets, state files or raw data are committed. Local config files such as `infra/backend.hcl` and `dbt/profiles.yml` are in `.gitignore`.
- Access uses IAM Identity Center (SSO), not long-lived keys.
- The Athena workgroup stops any query that would scan more than 1 GB.
- Marts are stored as Parquet. Queries on them scan only a few kilobytes.

## Repository structure

```
infra/      Terraform: S3, Lambda, SSM, Glue tables, Athena workgroup
lambdas/    Lambda function code for the daily load
scripts/    Helper scripts (for example, splitting the data into daily files)
dbt/        dbt project: staging models, marts, tests
docs/       Design decisions, data profile, images
```

## Setup

Requirements: an AWS account with SSO access, Terraform, Python 3.

1. Clone the repo and create a virtual environment:
   ```
   python -m venv .venv
   .venv\Scripts\activate
   pip install -r requirements.txt
   ```
2. Create `infra/backend.hcl` with the name of your own Terraform state bucket (this file is not committed), then run in `infra/`:
   ```
   terraform init "-backend-config=backend.hcl"
   terraform apply
   ```
3. Copy `dbt/profiles.example.yml` to `dbt/profiles.yml` and replace `<ACCOUNT_ID>` with your account ID.
4. Log in and run dbt in the `dbt/` folder:
   ```
   aws sso login --profile pdm
   dbt run
   dbt test
   ```

## Status

| Area | Status |
|---|---|
| Ingestion (Lambda, S3, simulated clock) | done |
| Glue and Athena raw tables | done |
| dbt staging models | done |
| dbt tests | done |
| dbt marts | done |
| Dashboard | planned |
| Scheduled daily run and alerts | planned |
| Anomaly detection | planned |