"""Load maternal health data from the DHIS2 demo server into BigQuery."""

import os
from datetime import UTC, datetime

import requests
from google.cloud import bigquery

DHIS2_URL = os.environ.get("DHIS2_URL", "https://play.im.dhis2.org/stable-2-43-3")
# The demo server's published login. Set both variables to use any other DHIS2 instance.
DHIS2_AUTH = (
    os.environ.get("DHIS2_USER", "admin"),
    os.environ.get("DHIS2_PASSWORD", "district"),
)
START_DATE = "2025-01-01"
END_DATE = "2026-12-31"
DATASET = "raw_dhis2"

DATA_ELEMENTS = [
    "fbfJHSPpUQD",  # ANC 1st visit
    "cYeuwXTCPkU",  # ANC 2nd visit
    "Jtf34kNZhzP",  # ANC 3rd visit
    "hfdmMSPBgLG",  # ANC 4th or more visits
    "h0xKKjijTdI",  # Expected pregnancies
    "ybzlGLjWwnK",  # LLITN given at ANC 1st
    "rbkr8PL0rwM",  # Iron Folate given at ANC 3rd
    "gQNFkFkObU8",  # Live births
    "HZSdnO5fCUc",  # Still births
]

DATA_VALUE_SCHEMA = [
    bigquery.SchemaField(name, "STRING")
    for name in [
        "data_element",
        "period",
        "org_unit",
        "category_option_combo",
        "attribute_option_combo",
        "value",
        "stored_by",
        "created",
        "last_updated",
        "loaded_at",
    ]
]
ORG_UNIT_SCHEMA = [
    bigquery.SchemaField("id", "STRING"),
    bigquery.SchemaField("name", "STRING"),
    bigquery.SchemaField("level", "INT64"),
    bigquery.SchemaField("path", "STRING"),
]
NAMED_WITH_COMBO_SCHEMA = [
    bigquery.SchemaField("id", "STRING"),
    bigquery.SchemaField("name", "STRING"),
    bigquery.SchemaField("category_combo_id", "STRING"),
    bigquery.SchemaField("category_combo_name", "STRING"),
]


def get(path, params):
    response = requests.get(
        f"{DHIS2_URL}/api/{path}", params=params, auth=DHIS2_AUTH, timeout=300
    )
    response.raise_for_status()
    return response.json()


def shared(value, result, name):
    """DHIS2 moves a field shared by every value, such as a single org unit, to the top of the response."""
    return value.get(name, result.get(name))


def fetch_data_values(root_org_unit):
    """One request per data element keeps each national response a manageable size."""
    loaded_at = datetime.now(UTC).isoformat()
    rows = []
    for data_element in DATA_ELEMENTS:
        result = get(
            "dataValueSets.json",
            {
                "dataElement": data_element,
                "orgUnit": root_org_unit,
                "children": "true",
                "startDate": START_DATE,
                "endDate": END_DATE,
            },
        )
        for value in result.get("dataValues", []):
            rows.append(
                {
                    "data_element": shared(value, result, "dataElement"),
                    "period": shared(value, result, "period"),
                    "org_unit": shared(value, result, "orgUnit"),
                    "category_option_combo": value["categoryOptionCombo"],
                    "attribute_option_combo": shared(
                        value, result, "attributeOptionCombo"
                    ),
                    "value": value.get("value"),
                    "stored_by": value.get("storedBy"),
                    "created": value.get("created"),
                    "last_updated": value.get("lastUpdated"),
                    "loaded_at": loaded_at,
                }
            )
        print(f"{data_element}: {len(result.get('dataValues', []))} values")
    return rows


def with_category_combo(items):
    return [
        {
            "id": item["id"],
            "name": item["name"],
            "category_combo_id": item["categoryCombo"]["id"],
            "category_combo_name": item["categoryCombo"]["name"],
        }
        for item in items
    ]


def load(client, table, rows, schema):
    job_config = bigquery.LoadJobConfig(
        schema=schema, write_disposition="WRITE_TRUNCATE"
    )
    client.load_table_from_json(
        rows, f"{client.project}.{DATASET}.{table}", job_config=job_config
    ).result()
    print(f"Loaded {len(rows)} rows into {DATASET}.{table}")


def main():
    client = bigquery.Client.from_service_account_json(
        os.environ["DBT_GOOGLE_KEYFILE"], project=os.environ["DBT_BIGQUERY_PROJECT"]
    )
    dataset = bigquery.Dataset(f"{client.project}.{DATASET}")
    # Same region as the dbt profile, so the models can read these tables.
    dataset.location = "US"
    client.create_dataset(dataset, exists_ok=True)

    root = get("organisationUnits.json", {"level": 1, "fields": "id"})
    root_org_unit = root["organisationUnits"][0]["id"]

    org_units = get(
        "organisationUnits.json", {"fields": "id,name,level,path", "paging": "false"}
    )["organisationUnits"]
    data_elements = get(
        "dataElements.json",
        {
            "filter": f"id:in:[{','.join(DATA_ELEMENTS)}]",
            "fields": "id,name,categoryCombo[id,name]",
            "paging": "false",
        },
    )["dataElements"]
    category_option_combos = get(
        "categoryOptionCombos.json",
        {"fields": "id,name,categoryCombo[id,name]", "paging": "false"},
    )["categoryOptionCombos"]

    data_values = fetch_data_values(root_org_unit)

    # Everything is fetched before the first load, so a failed request leaves all
    # four tables from the previous run untouched. The loads themselves are separate
    # jobs, so a failure between them can still leave the tables out of step.
    load(client, "org_units", org_units, ORG_UNIT_SCHEMA)
    load(
        client,
        "data_elements",
        with_category_combo(data_elements),
        NAMED_WITH_COMBO_SCHEMA,
    )
    load(
        client,
        "category_option_combos",
        with_category_combo(category_option_combos),
        NAMED_WITH_COMBO_SCHEMA,
    )
    load(client, "data_values", data_values, DATA_VALUE_SCHEMA)


if __name__ == "__main__":
    main()
