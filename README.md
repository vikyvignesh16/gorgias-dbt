# gorgias_dbt

dbt project for the Gorgias Trustpilot Reviews pipeline. Transforms raw
scraped review and lead data in BigQuery into clean staging views and an
aggregated mart table ready for sales and growth analytics.

---

## What this pipeline does

1. Reads raw Trustpilot reviews and enriched leads from BigQuery
2. Cleans, casts, and documents them in staging views
3. Aggregates per-domain review metrics into an incremental mart table

---

## Requirements

- Python 3.13 (dbt-bigquery has a mashumaro incompatibility with 3.14)
- A Python 3.13 virtual environment with dbt-bigquery installed:

```bash
python3.13 -m venv ~/Vignesh_Python/gorgias_dbt_venv
source ~/Vignesh_Python/gorgias_dbt_venv/bin/activate
pip install dbt-bigquery
```

- A Google Cloud service account key with BigQuery Data Editor and Job User roles
- `~/.dbt/profiles.yml` configured (see below)

---

## profiles.yml

Place this at `~/.dbt/profiles.yml`:

```yaml
gorgias_dbt:
  target: dev
  outputs:
    dev:
      type: bigquery
      method: service-account
      project: gorgias-case-study-495423
      dataset: TrustPilot
      keyfile: /path/to/service_account.json
      threads: 1
      timeout_seconds: 300
      location: EU
    prod:
      type: bigquery
      method: service-account
      project: gorgias-case-study-495423
      dataset: TrustPilot_prod
      keyfile: /path/to/service_account.json
      threads: 4
      timeout_seconds: 300
      location: EU
```

---

## Environment variables

The upstream Python pipeline (which populates the source tables) requires:

```
GOOGLE_APPLICATION_CREDENTIALS=/path/to/service_account.json
ANTHROPIC_API_KEY=sk-ant-...
```

dbt itself uses the keyfile path set directly in `profiles.yml`.

---

## How to run

```bash
# Activate the venv
source ~/Vignesh_Python/gorgias_dbt_venv/bin/activate

# Run all models
dbt run

# Run only staging models
dbt run --select staging

# Run only the mart
dbt run --select mart_trustpilot__reviews

# Force a full refresh of the incremental mart
dbt run --select mart_trustpilot__reviews --full-refresh

# Run all tests
dbt test

# Check source freshness
dbt source freshness

# Run everything and test in one command
dbt build
```

---

## Model DAG

```
[BigQuery raw tables]
        │
        ├── trustpilot.reviews          (source)
        └── trustpilot.leads_enriched   (source)
                │
                ├── stg_trustpilot__reviews   (staging view)
                └── stg_trustpilot__leads     (staging view)
                            │
                            └── mart_trustpilot__reviews  (incremental table)
```

| Model | Materialization | Description |
|---|---|---|
| `stg_trustpilot__reviews` | view | Cleaned reviews — cast types, review_length, is_anonymous |
| `stg_trustpilot__leads` | view | Cleaned leads — trimmed strings, cast review_count |
| `mart_trustpilot__reviews` | incremental table | Per-domain aggregated review metrics |

---

## Tests

Tests are defined in `models/staging/schema.yml` and `models/marts/schema.yml`.

| Model | Tests |
|---|---|
| `stg_trustpilot__reviews` | domain not_null, star_rating not_null + accepted_values [1-5], date_published not_null, company_replied not_null, review_length not_null, is_anonymous not_null |
| `stg_trustpilot__leads` | domain not_null + unique, status accepted_values, review_count not_null |
| `mart_trustpilot__reviews` | domain not_null + unique, total_reviews not_null, avg_rating not_null |

---

## Source freshness

Freshness is configured on the `reviews` source table using `date_published`
as a proxy for load time. Run `dbt source freshness` to check.

| Source | Warn after | Error after |
|---|---|---|
| `trustpilot.reviews` | 24 hours | 48 hours |

> **Production note:** For accurate freshness tracking, add a `loaded_at TIMESTAMP`
> column (set to `CURRENT_TIMESTAMP()`) in the Python ingestion layer (`bq_writer.py`),
> then update `loaded_at_field` in `sources.yml` to point to that column.
> Apply the same pattern to `leads_enriched`.

---

## Incremental strategy

`mart_trustpilot__reviews` uses `materialized='incremental'` with `unique_key='domain'`.

On each run, it identifies domains that have received new reviews since the last run
(by comparing `date_published` against `latest_review` already in the mart), recomputes
all aggregates for those domains, and MERGEs the results. Domains with no new activity
are untouched.

Use `--full-refresh` to recompute all domains from scratch.

---

## Production scheduling

**Option A — dbt Cloud**
- Connect the GitHub repo to dbt Cloud
- Set up a job: `dbt build` (runs + tests in one command)
- Schedule daily after the Python pipeline completes (e.g. 06:00 UTC)
- Enable Slack/email alerts on job failure

**Option B — cron + CLI**
```bash
# Run at 06:00 UTC daily
0 6 * * * source ~/Vignesh_Python/gorgias_dbt_venv/bin/activate && \
  cd ~/Vignesh_Python/gorgias_dbt && \
  dbt build --target prod >> /var/log/dbt_run.log 2>&1
```

**Recommended full daily schedule:**
1. `python3 main.py` — scrape new reviews (runs ~90 min for 1000 domains)
2. `python3 -c "from modules import llm_analyser; llm_analyser.run_analysis()"` — LLM analysis
3. `dbt build` — transform + test

---

## Repository

Source: https://github.com/vikyvignesh16/gorgias-trust-pilot-reviews
