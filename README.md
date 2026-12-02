# dbt-lakehouse-template

[![ci](https://github.com/Renato425636/dbt-lakehouse-template/actions/workflows/ci.yml/badge.svg)](https://github.com/Renato425636/dbt-lakehouse-template/actions/workflows/ci.yml)
![dbt](https://img.shields.io/badge/dbt-1.9-FF694B?logo=dbt&logoColor=white)
![DuckDB](https://img.shields.io/badge/DuckDB-local_warehouse-FFF000?logo=duckdb&logoColor=black)
![License](https://img.shields.io/badge/license-MIT-informational)

<img src="docs/cover.png" alt="dbt-lakehouse-template" width="100%">

A dbt project laid out the way I structure analytics layers in production: **staging → intermediate → marts**, with model contracts on the marts, an idempotent incremental fact table that absorbs late events, and tests that catch the bugs that actually happen (duplicates, fan-out joins, broken references).

It runs end to end on DuckDB with synthetic data, so `dbt build` works on a laptop and in CI with no warehouse account. The same models run on BigQuery by switching the profile.

## Layers

```mermaid
flowchart LR
  subgraph raw[raw: seeds as sources]
    E[raw_order_events]
    I[raw_order_items]
    C[raw_customers]
    P[raw_products]
  end
  subgraph stg[staging: clean, typed, deduplicated]
    SE[stg_order_events]
    SI[stg_order_items]
    SC[stg_customers]
    SP[stg_products]
  end
  subgraph int[intermediate: business logic]
    OS[int_order_state]
    OA[int_order_amounts]
  end
  subgraph mart[marts: contracts enforced]
    F[fct_orders · incremental]
    D[dim_customers]
    R[mart_daily_revenue]
  end
  E --> SE --> OS --> F
  I --> SI --> OA --> F
  P --> SP
  C --> SC --> D
  F --> D
  F --> R
  D --> R
  R --> X((commerce dashboard · exposure))
```

| Layer | Rule |
|---|---|
| staging | One model per source table. Rename, cast, normalise (`lower(status)`), deduplicate. No joins, no business logic. Views. |
| intermediate | Business logic that more than one mart needs: latest order state, order amounts. Views. |
| marts | What consumers query. Tables, documented, **schema enforced by dbt contracts**. Metric definitions (GMV, cancellation rate) live here once. |

## The source data is deliberately messy

`scripts/generate_seeds.py` produces 2,000 orders with the problems real sources have:

- **duplicate events** from at-least-once delivery (about 3% of orders);
- **mixed-case statuses** (`PAID` and `paid`);
- **late-arriving events** whose `ingested_at` is hours after `event_ts`.

Staging removes them, and tests prove it.

## Design decisions

| Decision | Rejected alternative | Impact |
|---|---|---|
| Incremental `fct_orders` with a `late_arrival_lookback_days` window and `delete+insert` on `order_id` | Append-only incremental | Late and corrected events update the order instead of being lost; re-running a window is idempotent (CI proves incremental equals full refresh) |
| Model contracts (`contract: enforced`) on marts | Documentation only | A change that drops or retypes a mart column fails `dbt build` before consumers see it |
| Deduplicate in staging with `qualify row_number()` | Deduplicate in each mart | One place to get it right; every downstream model inherits it |
| Metric definitions in `mart_daily_revenue` | Each dashboard computes GMV | One definition of GMV and cancellation rate across every report |
| Custom generic test instead of `dbt_utils` | Package dependency | Zero packages to install; CI does not depend on the package hub |

## Tests

| Test | Catches |
|---|---|
| `unique` / `not_null` on keys | duplicates and missing keys |
| `accepted_values` on status | new or mis-cased status values from the source |
| `relationships` | orders pointing to unknown customers, items to unknown products |
| unique `(order_id, line_number)` | duplicated order lines |
| `assert_order_totals_reconcile` | fan-out joins and dropped lines: order gross must equal the sum of its lines |
| `assert_no_duplicate_events_reach_marts` | duplicate events inflating order counts |
| `assert_cancellation_rate_in_range` | rate outside [0, 1] |
| contracts | column dropped, renamed or retyped in a mart |
| `scripts/check_idempotency.py` | incremental drift: incremental run must equal a full refresh |

## Run it

```bash
python -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
export DBT_PROFILES_DIR=.
python scripts/generate_seeds.py   # optional: seeds are committed
dbt seed
dbt build --exclude resource_type:seed
dbt docs generate && dbt docs serve
```

## On BigQuery

Add a `bigquery` target to `profiles.yml`. For the fact table, add `partition_by={'field': 'order_date', 'data_type': 'date'}` and `cluster_by=['customer_id', 'status']`, and switch the incremental strategy to `merge`. Why those choices: [partitioning and clustering notes](https://github.com/Renato425636/data-system-design/blob/main/topics/02-bigquery-partitioning-clustering.md).

## Related writing

- [A data catalog as context for AI agents](https://renato425636.github.io/blog/catalogo-para-agentes/)
- [Migrating legacy pipelines to serverless without losing trust in the data](https://renato425636.github.io/blog/migracao-serverless/)

## Author

**Renato Parente**, Data Engineer · São Paulo, Brazil

[Portfolio](https://renato425636.github.io/) · [Blog](https://renato425636.github.io/blog/) · [LinkedIn](https://linkedin.com/in/renato-assis-schiavon-parente) · [GitHub](https://github.com/Renato425636) · renatoassisparente@gmail.com

## License

MIT
