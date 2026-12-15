# Predictive Maintenance Pipeline on AWS

A batch data pipeline on AWS. It loads daily machine data into a data lake, models it with dbt on Athena and checks data quality with automated tests. A three-page Power BI dashboard shows the results. Automation and anomaly detection are planned.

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

The pipeline simulates a daily feed. A parameter in SSM Parameter Store holds the last loaded day. Each run of the Lambda function loads the next day from the source bucket into `raw/` and moves the parameter forward. Data up to 2015-11-30 was loaded as a backfill and the Lambda continues from 2015-12-01.

The load is idempotent: running the same day twice does not create duplicates. See `docs/design_decisions.md` for details and known limits.

## Data model

The pipeline has three layers:

- **Raw:** source files as delivered, stored unchanged in S3
- **Staging:** one model per source table, with clean column names and data types
- **Marts:** tables for analysis and the dashboard

`mart_machine_day` has one row per machine and day. It combines daily sensor aggregates (average and maximum), machine data (model, age) and daily counts of errors, maintenance events and failures.

![dbt lineage graph](docs/images/dbt_lineage.png)

The diagram below shows the tables and how they connect. All marts are linked to `stg_machines` by `machine_id`. The daily tables share the key `machine_id` + `measured_day`.

![Data model](docs/images/data_model.png)

- `mart_telemetry_daily` – daily sensor averages and maxima per machine
- `mart_machine_day` – adds model, age, error, maintenance and failure counts
- `mart_machine_day_metrics` – adds 7-day averages, 30-day z-scores and the target `failure_within_2d`
- `mart_zscore_signal` – largest z-score per day, bucketed for the early-warning analysis
- `mart_machine_scorecard` – latest status per machine for the dashboard

The editable source is in [`docs/data_model.mmd`](docs/data_model.mmd).



### Data quality

dbt tests run on every model. They check that keys and timestamps are not empty, that every machine exists in the machine list and that error and component codes only contain expected values.


## Dashboard

The dashboard is built in Power BI Desktop and reads the dbt marts from Athena (import mode). It has three pages.

**1. Overview** – fleet size, total failures, mean time between failures (MTBF), failures per week and per machine model and the top machines by failures. Filters for period and machine model.

![Overview page](docs/images/dashboard_overview.png)

**2. Machine scorecard** – one row per machine with age, failures, recent errors, days since maintenance and an anomaly score. The score is the largest deviation of any sensor from the machine's own 30-day average, in standard deviations (orange = 2 or more, red = 3 or more).

![Machine scorecard](docs/images/dashboard_scorecard.png)

**3. Early warning** – tests whether error messages or sensor drift come before a failure.

![Early warning page](docs/images/dashboard_early_warning.png)

## Early-warning results

The question: can we see a failure coming 1–2 days ahead?

| Signal | Failure within 2 days |
|---|---|
| No error messages in the last 2 days | 4.1 % |
| 1 error message | 3.3 % |
| 2 error messages | 1.9 % |
| Sensor deviation (z-score) below 1 | 0.0 % |
| z-score 1–2 | 0.4 % |
| z-score 2–3 | 5.2 % |
| **z-score 3 or more** | **24.6 %** |

- **Error messages alone do not predict failures.** The failure rate does not rise after errors.
- **Sensor deviation does.** Days with a z-score of 3 or more are about 6 times as likely to be followed by a failure as an average day (about 4 %).
- Of 614 failures in the period with a full 30-day baseline, **532 (87 %)** had such an alert in the 2 days before.
- A check showed that the effect is not caused by days right after an earlier failure.

**Limits**
- This is a simple threshold on the same data, not a trained model. There is no train/test split.
- The dataset is public and most likely synthetic. Real machines may behave differently.
- The alert is noisy: about 2,079 alerts (about 7 per day for 100 machines) and at least three out of four are false alarms.

The signal is built in dbt (`mart_zscore_signal`) and covered by data tests.

## Business case

The numbers below are an **illustration with assumed costs**. Only the alert and failure counts come from the data. The cost values are made up and should be replaced with real figures.

Facts from the data (305 days, 100 machines): 532 failures had an alert before them and there were 2,079 alerts in total.

| Assumption | Cautious | Base | Optimistic |
|---|---|---|---|
| Cost of an unplanned failure | CHF 3,000 | CHF 5,000 | CHF 8,000 |
| Cost of a planned repair | CHF 1,000 | CHF 1,000 | CHF 1,000 |
| Cost of one inspection per alert | CHF 300 | CHF 200 | CHF 150 |
| Share of alerted failures that can be prevented | 25 % | 50 % | 70 % |
| **Net result** | **−CHF 358,000** | **+CHF 648,000** | **+CHF 2,295,000** |

- In the base case, savings are about 2.6 times the cost of the inspections.
- The break-even point is a prevention share of about 20 %. Below that, the alerts cost more than they save.
- In the cautious case the many false alarms make the alert not worth it. A higher threshold would reduce them. This is a topic for the anomaly-detection step.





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
| Dashboard | done |
| Scheduled daily run and alerts | planned |
| Anomaly detection | planned |