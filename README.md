# theLook eCommerce in dbt

A dbt Core project on Google BigQuery that turns the public
[theLook eCommerce](https://console.cloud.google.com/marketplace/product/bigquery-public-data/thelook-ecommerce)
dataset, a fictional online clothing store, into tables for sales reporting.

It answers four questions:

- How much revenue does each order bring in, once cancelled and returned items are removed? (`fct_orders`)
- Who are the customers, and how many come back to buy again? (`dim_customers`)
- How do orders, customers and revenue change month by month? (`monthly_revenue`)
- What share of delivered items are returned each month? (`monthly_return_rate`)

The project layout follows Mike Shakhomirov's DataCamp tutorial
[What is dbt?](https://www.datacamp.com/tutorial/what-is-dbt).

## Layout

```
my_dbt/
  dbt_project.yml                 materializations and datasets per folder
  profiles.yml                    connection settings, read from environment variables
  macros/
    generate_schema_name.sql      use the configured dataset name as-is
    generate_alias_name.sql       optional per-developer suffix on table names
  models/
    src/thelook/
      _sources.yml                the four public tables, with key tests
      _thelook__models.yml        tests and docs for the base models
      base/                       one view per source table: renames, types, lowercased statuses
    marts/sales/
      _sales__models.yml          tests, docs and the unit test
      fct_orders.sql
      dim_customers.sql
      monthly_revenue.sql
    marts/indicators/
      _indicators__models.yml     indicator definition, tests and the unit test
      monthly_return_rate.sql
  tests/
    assert_return_rate_is_valid.sql   fails if the indicator breaks its own definition
```

Data flows from the public dataset through views in `base_<target>` to tables in `analytics_<target>`:

| Layer | Materialized as | dev | prod |
|---|---|---|---|
| Source | public tables | `bigquery-public-data.thelook_ecommerce` | same |
| Base | views | `base_dev` | `base_prod` |
| Marts | tables | `analytics_dev` | `analytics_prod` |

## Setup

You need Python 3.11 to 3.13 and a Google Cloud project with BigQuery enabled.
The BigQuery sandbox (no billing account) is enough; sandbox tables expire after 60 days.

1. In the Google Cloud console, go to IAM > Service Accounts and create a service account with the
   roles BigQuery Data Editor and BigQuery Job User. Create a JSON key for it and save it outside this
   repo, for example in `~/.dbt/`.

2. Install dbt:

   ```sh
   python3 -m venv venv
   source venv/bin/activate
   pip install -r requirements.txt
   ```

3. Tell dbt which project and key to use:

   ```sh
   export DBT_BIGQUERY_PROJECT=your-project-id
   export DBT_GOOGLE_KEYFILE="$HOME/.dbt/your-key-file.json"
   ```

4. Check the connection from inside `my_dbt/`. dbt reads the `profiles.yml` in the current folder.

   ```sh
   cd my_dbt
   dbt debug
   ```

## Running

From `my_dbt/`:

```sh
dbt build                                          # models, data tests and the unit test, in order
dbt build -t prod                                  # same, writing to the prod datasets
dbt build --vars '{apply_alias_suffix: _yourname}' # dev tables named fct_orders_yourname, ...
dbt test --select "test_type:unit"                 # only the unit tests
dbt test --select "test_type:unit" --vars '{apply_alias_suffix: _yourname}'  # same, after a suffixed build
dbt docs generate && dbt docs serve                # documentation site and lineage graph
```

## Design notes

- Revenue counts an item's sale price unless the item was cancelled or returned. It is worked out per
  item rather than per order, because one order can contain both kept and returned items. The unit test
  in `_sales__models.yml` covers this.
- `monthly_return_rate` is built like an M&E indicator: a written definition, a numerator
  (returned items) and a denominator (delivered items) kept as their own columns, and the rate
  derived from them. Only delivered items can be returned, so items still processing, in transit
  or cancelled are left out of the denominator instead of being counted as kept. A singular test
  checks the numerator never exceeds the denominator and the rate stays between 0 and 1.
- Prices arrive as floats with rounding noise, so the base layer converts them to `numeric` rounded to cents. Totals then add up exactly.
- The base layer drops customer names, emails and street addresses. No model needs them, and leaving
  them out early means they can't leak into a mart.
- Marts are full-refresh tables, not incremental models. On BigQuery, dbt's incremental models use
  `MERGE`, which the sandbox doesn't allow, and the dataset is small enough to rebuild in full on every run.
- `generate_schema_name` is overridden because dbt's default would prefix every dataset with the
  target dataset (`source_base_dev`).
- The service account key is never stored in the repo. `profiles.yml` only reads environment variables,
  and `.gitignore` excludes all `.json` files.
