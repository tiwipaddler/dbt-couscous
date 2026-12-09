# dbt on BigQuery: from ecommerce practice to maternal health data

A dbt Core project on Google BigQuery with two data sources. The first, a public ecommerce dataset,
is where I set up the project and its testing. The second, maternal health data from DHIS2, is what
I am now building toward: antenatal care and birth indicators defined the way M&E teams define them,
with data quality checks that catch reporting errors.

## How it started

The setup follows Mike Shakhomirov's DataCamp tutorial
[What is dbt?](https://www.datacamp.com/tutorial/what-is-dbt). I chose it because it sets dbt up the
way a data team runs it, not just as a place to write SQL: separate dev, test and prod datasets on
BigQuery, macros that control how datasets and tables are named, data tests, unit tests and generated
documentation. The two naming macros in `my_dbt/macros/` are adapted from it. The models, tests and
indicators are my own.

## Learning the setup on ecommerce data

I started with [theLook eCommerce](https://console.cloud.google.com/marketplace/product/bigquery-public-data/thelook-ecommerce),
a public BigQuery dataset of a fictional online clothing store. Its tables are tidy and joined by IDs,
so I could get the whole system working before taking on messier data: cleaning raw tables in a base
layer, building tested reporting tables, and reviewing every change through pull requests.

The models answer four questions:

- How much revenue does each order bring in, once cancelled and returned items are removed? (`fct_orders`)
- Who are the customers, and how many come back to buy again? (`dim_customers`)
- How do orders, customers and revenue change month by month? (`monthly_revenue`)
- What share of delivered items are returned each month? (`monthly_return_rate`)

The return rate was a rehearsal for the health work. It is built like an M&E indicator, with a written
definition and its numerator and denominator in separate columns, and its denominator choice decides
whether the rate is honest (see the design notes).

## Now: maternal health data from DHIS2

DHIS2 is the health information system many ministries of health use for routine facility reporting.
This project uses the public DHIS2 demo database, which is based on Sierra Leone. It contains only
aggregate counts, such as the number of first antenatal visits at a facility in a month, and no
individual patient records.

### How the data is loaded

`dhis2_data/dhis2_to_bigquery.py` pulls the figures from the DHIS2 API and loads them into a
`raw_dhis2` dataset in BigQuery, unchanged. All cleaning happens in dbt.

```
DHIS2 demo server  →  dhis2_data/dhis2_to_bigquery.py  →  raw_dhis2 (BigQuery)  →  dbt models
```

It loads four tables:

- `data_values`: one row per reported figure, for 9 data elements from January 2025 to December 2026:
  the four antenatal care (ANC) visits, expected pregnancies, bed nets given at the first visit, iron
  folate given at the third visit, live births and still births
- `org_units`: the country, districts, chiefdoms and facilities
- `data_elements`: each data element and the category set it should be reported under
- `category_option_combos`: every category code, such as Fixed or Outreach, and its category set

The first load brought in 236,184 values from 1,344 org units. Pregnancy-related deaths are not loaded:
the demo database has no values for them in these years.

### What the raw data already shows

Checking one facility's antenatal visits by hand before writing any models turned up the problems the
models need to handle:

- Values recorded under the wrong category set, such as antenatal visits under "Under 5 years"
- An outlier: 700 outreach visits in a month when the facility usually reports under 12
- Months that are still being reported
- Coverage above 100%, because expected pregnancies is an estimate and women also visit facilities
  outside their own area

## What the analysis aims to show

This part is in progress, added in small pull requests.

- **Antenatal care indicators by district and year:** ANC 1 and ANC 4 coverage, the dropout between
  first and fourth visits, and the share of visits where bed nets and iron folate were given. Each has
  a written definition, with its numerator and denominator in separate columns.
- **Stillbirth rate by district and year.** Reported by district, not facility, because small counts
  give unstable rates and can identify individuals.
- **Data quality checks that flag problems for follow-up rather than hiding them:** invalid categories,
  outliers, incomplete periods, and districts reporting more fourth visits than first visits.

The limits are part of the result:

- Visit counts are not linked to individual women, so the dropout rate compares first and fourth visits
  in the same year, not the same women.
- Routine reporting undercounts, especially outside health facilities.
- These are monitoring indicators. Measuring the impact of a programme would need a comparison group,
  which the demo data does not have.
- The data is from the Sierra Leone demo database, not Kenya.

## Layout

```
dhis2_data/
  dhis2_to_bigquery.py            loads the DHIS2 demo data into BigQuery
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

Data flows from the sources through views in `base_<target>` to tables in `analytics_<target>`:

| Layer | Materialized as | dev | prod |
|---|---|---|---|
| Source | public or raw tables | `bigquery-public-data.thelook_ecommerce`, `raw_dhis2` | same |
| Base | views | `base_dev` | `base_prod` |
| Marts | tables | `analytics_dev` | `analytics_prod` |

## Setup

You need Python 3.11 to 3.13 and a Google Cloud project with BigQuery enabled.
The BigQuery sandbox (no billing account) is enough; sandbox tables expire after 60 days.

1. In the Google Cloud console, go to IAM > Service Accounts and create a service account with the
   roles BigQuery Data Editor and BigQuery Job User. Create a JSON key for it and save it outside this
   repo, for example in `~/.dbt/`.

2. Install dbt and the loading script's dependencies:

   ```sh
   python3 -m venv venv
   source venv/bin/activate
   pip install -r requirements.txt
   ```

3. Tell dbt and the script which project and key to use:

   ```sh
   export DBT_BIGQUERY_PROJECT=your-project-id
   export DBT_GOOGLE_KEYFILE="$HOME/.dbt/your-key-file.json"
   ```

4. Load the DHIS2 data, from the repo's root folder:

   ```sh
   python dhis2_data/dhis2_to_bigquery.py
   ```

5. Check the connection from inside `my_dbt/`. dbt reads the `profiles.yml` in the current folder.

   ```sh
   cd my_dbt
   dbt debug
   ```

## Running

From `my_dbt/`:

```sh
dbt build                                          # models, data tests and the unit tests, in order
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
- Prices arrive as floats with rounding noise, so the base layer converts them to `numeric` rounded to
  cents. Totals then add up exactly.
- The base layer drops customer names, emails and street addresses. No model needs them, and leaving
  them out early means they can't leak into a mart.
- Marts are full-refresh tables, not incremental models. On BigQuery, dbt's incremental models use
  `MERGE`, which the sandbox doesn't allow, and the datasets are small enough to rebuild in full on
  every run.
- The DHIS2 script replaces its four tables on every run instead of adding to them. DHIS2 figures
  change when facilities send late reports or corrections, and adding rows would count values twice.
  It fetches everything before loading anything, so a failed request leaves the previous load intact.
- `generate_schema_name` is overridden because dbt's default would prefix every dataset with the
  target dataset (`source_base_dev`).
- The service account key is never stored in the repo. `profiles.yml` only reads environment variables,
  and `.gitignore` excludes all `.json` files.
