# dbt projects on BigQuery

dbt Core projects on Google BigQuery, each in its own folder.

## ecommerce_test

A practice project for setting up dbt on BigQuery, built on
[theLook eCommerce](https://console.cloud.google.com/marketplace/product/bigquery-public-data/thelook-ecommerce),
a public dataset of a fictional online store. The setup follows Mike Shakhomirov's DataCamp tutorial
[What is dbt?](https://www.datacamp.com/tutorial/what-is-dbt).

Objective: clean the raw tables and build tested reporting tables for order revenue, customer history,
monthly revenue and a monthly return rate.

## maternal_health

Objective: turn routine maternal health data from DHIS2 into antenatal care and birth indicators by
district and year, with data quality checks that flag reporting errors.

The data comes from the public DHIS2 demo server and is loaded into BigQuery by
`dhis2_data/dhis2_to_bigquery.py`. It contains only aggregate counts, no patient records.

## Run it yourself

You need Python 3.11 to 3.13 and a Google Cloud project with BigQuery enabled. The BigQuery sandbox
(no billing account) is enough.

1. In the Google Cloud console, go to IAM > Service Accounts and create a service account with the
   roles BigQuery Data Editor and BigQuery Job User. Create a JSON key for it and save it outside this
   repo, for example in `~/.dbt/`.

2. Install the requirements, from the repo's root folder:

   ```sh
   python3 -m venv venv
   source venv/bin/activate
   pip install -r requirements.txt
   ```

3. Tell dbt and the loading script which project and key to use:

   ```sh
   export DBT_BIGQUERY_PROJECT=your-project-id
   export DBT_GOOGLE_KEYFILE="$HOME/.dbt/your-key-file.json"
   ```

4. Build the ecommerce project. Every model is built and every test should pass.

   ```sh
   cd ecommerce_test
   dbt debug
   dbt build
   cd ..
   ```

5. Load the DHIS2 data and build the maternal health project. The data quality checks report problems
   in the demo data as warnings, so warnings here are expected. Errors are not.
   The loader replaces the four `raw_dhis2` tables in the selected project. Use a dedicated
   project, or back up those tables first.

   ```sh
   python dhis2_data/dhis2_to_bigquery.py
   cd maternal_health
   dbt build
   cd ..
   ```

6. To see each project's models, column descriptions and lineage graph, run this inside the project's
   folder:

   ```sh
   dbt docs generate && dbt docs serve
   ```
