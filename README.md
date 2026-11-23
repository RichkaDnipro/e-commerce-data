# E-commerce Data Quality

![data-quality](../../actions/workflows/data-quality.yml/badge.svg)

A small, end-to-end version of what a Data Quality Engineer does: take messy real-world data, define what "good" looks like, and automatically catch every row that breaks a rule.

Dataset: [Olist Brazilian E-commerce](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce): ~100k real orders (2016–2018) across 9 linked CSV files.

## How it works

```
CSV files ──COPY──▶ staging.*  ──03_transform.sql──▶  core.*          (clean, fully constrained)
                    (no constraints,                 quarantine.rejects (bad rows + reason, as JSONB)
                     bad rows get in)
                          │                                │
                          └──────── checks/**/*.sql ───────┘
                                       │
                          pytest (core must be clean) + Markdown report
```

1. **Staging**: raw CSVs are loaded as-is into typed tables with *no* keys or constraints, so every bad row lands.
2. **Transform**: every staging row gets a `reject_reason` (`CASE … END` + `ROW_NUMBER()` for duplicates). Good rows go to `core`, bad ones to `quarantine.rejects` with the original record as JSONB. Rejections cascade: items, payments and reviews of a rejected order are quarantined as `parent order rejected`.
3. **Core**: normalized schema with primary keys, foreign keys, `NOT NULL`, `CHECK` constraints and domains (`hex_id`, `zip_prefix`). The database itself refuses bad data.
4. **Checks**: one SQL file per rule, each returning the rows that break it. The same query runs against `staging` (to measure the problems) and `core` (to prove they're gone).
5. **Tests & CI**: pytest turns each check into a test. GitHub Actions spins up PostgreSQL, downloads the data, loads it and runs everything on every push. The report is published in the job summary.

## Data model (core)

```mermaid
erDiagram
    states ||--o{ customers : "customer_state"
    states ||--o{ sellers : "seller_state"
    states ||--o{ geolocation : "geolocation_state"
    customers ||--|| orders : places
    orders ||--|{ order_items : contains
    orders ||--|{ order_payments : "paid by"
    orders ||--o{ order_reviews : "reviewed in"
    products ||--o{ order_items : "sold as"
    sellers ||--o{ order_items : ships
    product_categories ||--o{ products : groups
    customers }o..o{ geolocation : "zip prefix (soft link)"
    sellers }o..o{ geolocation : "zip prefix (soft link)"

    customers {
        hex_id customer_id PK
        hex_id customer_unique_id
        zip_prefix customer_zip_code_prefix
        text customer_city
        char2 customer_state FK
    }
    orders {
        hex_id order_id PK
        hex_id customer_id FK "UNIQUE"
        text order_status "CHECK in 8 statuses"
        timestamp order_purchase_timestamp
        timestamp order_approved_at "CHECK >= purchase"
        timestamp order_delivered_carrier_date "CHECK >= purchase"
        timestamp order_delivered_customer_date "CHECK >= carrier"
        timestamp order_estimated_delivery_date
    }
    order_items {
        hex_id order_id PK, FK
        int order_item_id PK
        hex_id product_id FK
        hex_id seller_id FK
        numeric price "CHECK > 0"
        numeric freight_value "CHECK >= 0"
    }
    order_payments {
        hex_id order_id PK, FK
        int payment_sequential PK
        text payment_type "CHECK in 4 types"
        int payment_installments "CHECK >= 1"
        numeric payment_value "CHECK >= 0"
    }
    order_reviews {
        hex_id review_id PK
        hex_id order_id FK
        smallint review_score "CHECK 1..5"
        timestamp review_creation_date
        timestamp review_answer_timestamp
    }
    products {
        hex_id product_id PK
        text product_category_name FK
        int product_weight_g
    }
    product_categories {
        text product_category_name PK
        text product_category_name_english
        bool is_manual_patch
    }
    sellers {
        hex_id seller_id PK
        zip_prefix seller_zip_code_prefix
        char2 seller_state FK
    }
    geolocation {
        int geolocation_id PK
        zip_prefix geolocation_zip_code_prefix
        float geolocation_lat "CHECK inside Brazil"
        float geolocation_lng "CHECK inside Brazil"
    }
    states {
        char2 state_code PK
    }
```

The zip prefix is not unique in `geolocation` (one prefix ≈ many coordinates), so customers/sellers link to it softly and the link is monitored by a check instead of a foreign key.

## Rules

38 checks in 6 dimensions, registered in [`checks/checks.yml`](checks/checks.yml). Each one is a plain SQL file in [`checks/`](checks).

- **error** checks must return **0 rows** in `core`.
- **warn** checks are known, accepted imperfections in the source. They must stay **below a threshold** (`max_ratio`), so a sudden spike still fails the build.

| Dimension | Examples | Technique |
|---|---|---|
| Completeness | delivered orders with no delivery date, orders with no payment, shipped orders with no items | `IS NULL`, `LEFT JOIN … IS NULL` |
| Uniqueness | duplicate `review_id`, duplicate geolocation rows, duplicate `(order_id, order_item_id)` | `ROW_NUMBER() OVER (PARTITION BY …)` |
| Referential integrity | items without product/seller/order, products with an untranslated category, unknown zip prefixes | `LEFT JOIN … WHERE p.id IS NULL`, `NOT EXISTS` |
| Validity | non-positive prices, review score outside 1–5, unknown payment type, coordinates outside Brazil | ranges, allow-lists, regex |
| Consistency | carrier pickup before purchase, delivery before pickup, payments ≠ items + freight | timestamp ordering, CTE + `SUM() OVER` |
| Reconciliation | staging rows = core rows + quarantined rows, total payment value preserved | cross-schema counts and sums |

## What I found in the raw data

From [`reports/dq_report.md`](reports/dq_report.md) (generated by `python -m dq.report`):

| Problem | Rows | What happens |
|---|---:|---|
| Fully duplicated geolocation rows | **261,831** (26% of the table) | deduplicated |
| Geolocation points outside Brazil (e.g. in Europe) | 42 | quarantined |
| Duplicate `review_id` (same review attached to several orders) | 814 | latest kept, rest quarantined |
| Carrier picked up the order *before* it was purchased | 166 | order quarantined |
| Customer received the order *before* the carrier picked it up | 23 | order quarantined |
| Orders marked `delivered` with no delivery date | 8 | order quarantined |
| Canceled orders that still have a delivery date | 6 | order quarantined |
| `invoiced`/`shipped` orders with no items | 3 | order quarantined |
| Payments with type `not_defined` / 0 installments | 3 / 2 | payment quarantined |
| Orders with no (valid) payment | 1 (+5 after the above) | order quarantined |
| Products whose category has no English translation (`pc_gamer`, `portateis_cozinha_e_preparadores_de_alimentos`) | 13 | translation patched (`is_manual_patch = true`) |
| Orders where payments ≠ items + freight (diff > 0.01) | 303 (0.3%) | **warn**, kept |
| Products without category | 610 (1.9%) | **warn**, kept |
| Customer zip prefixes missing from geolocation | 278 (0.3%) | **warn**, kept |
| Delivered before payment approval | 61 | **warn**, kept |

In total **212 orders** were rejected, and with them 258 items, 216 payments and 211 reviews. Reconciliation confirms nothing was lost: every staging row is either in `core` or in `quarantine.rejects`, and the total payment value matches to the cent.

**A bug the tests caught:** the first version of the transform checked "order has a payment" against *all* staging payments. Five orders whose only payment was later quarantined (`not_defined` type) slipped into `core` with no payment at all, and `orders_without_payments` failed on `core`. The rule now only counts valid payments.

## Run it locally

Requirements: Python 3.12+, PostgreSQL 15+ (or Docker).

```bash
docker compose up -d
python -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt

./scripts/download_data.sh
python -m dq.load
pytest -v
python -m dq.report
```

The connection string defaults to `postgresql://postgres:postgres@localhost:5432/olist` and can be overridden with `DATABASE_URL`. `OLIST_DATA_DIR` changes where the CSVs are read from.

## Project layout

```
sql/01_staging.sql        raw tables, no constraints
sql/02_core.sql           normalized schema with PK/FK/CHECK + quarantine table
sql/03_transform.sql      staging -> core / quarantine
checks/checks.yml         rule registry: dimension, severity, threshold
checks/<dimension>/*.sql  one query per rule, returns violating rows
dq/                       loader, check runner, report
tests/                    pytest suite
.github/workflows/        CI: Postgres service, load, test, report
```
