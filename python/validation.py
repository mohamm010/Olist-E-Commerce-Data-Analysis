import pandas as pd
from data_loader import load_datasets



DATASET_GRAIN = {
    "customers": {
        "grain": "One row per customer record",
        "key": "customer_id"
    },
    "geolocation": {
        "grain": "Multiple location records per ZIP code prefix",
        "key": "No unique key"
    },
    "order_items": {
        "grain": "One row per order line item",
        "key": "(order_id, order_item_id)"
    },
    "order_payments": {
        "grain": "One row per payment record",
        "key": "(order_id, payment_sequential)"
    },
    "order_reviews": {
        "grain": "One row per review-order pair",
        "key": "(review_id, order_id)"
    },
    "orders": {
        "grain": "One row per order",
        "key": "order_id"
    },
    "products": {
        "grain": "One row per product",
        "key": "product_id"
    },
    "sellers": {
        "grain": "One row per seller",
        "key": "seller_id"
    },
    "category_translation": {
        "grain": "One row per product category",
        "key": "product_category_name"
    }
}


def check_primary_key(df, table_name, key_columns):

    # Check for missing values
    null_count = df[key_columns].isna().any(axis=1).sum()

    # Check for duplicate keys
    duplicate_count = df.duplicated(subset=key_columns).sum()

    print(f"\nPrimary Key: {table_name} -> {key_columns}")
    print(f"Null records: {null_count}")
    print(f"Duplicate records: {duplicate_count}")

    return {
        "null_records": null_count,
        "duplicate_records": duplicate_count
    }

def validate_primary_keys(datasets):

    results = {}

    for table_name, metadata in DATASET_GRAIN.items():

        key_columns = metadata["key"]

        if key_columns == "No unique key":
            print(f"\n{table_name}: No defined primary key")
            continue

        if isinstance(key_columns, str):
            key_columns = (
                key_columns
                .strip("()")
                .replace(" ", "")
                .split(",")
            )

        results[table_name] = check_primary_key(
            datasets[table_name],
            table_name,
            key_columns
        )

    return results

def check_foreign_key(
    child_df,
    child_column,
    parent_df,
    parent_column
):
    invalid_keys = child_df.loc[
        child_df[child_column].notna()
        & ~child_df[child_column].isin(parent_df[parent_column]),
        child_column
    ]

    print(f"Foreign Key: {child_column} -> {parent_column}")
    print(f"Invalid records: {len(invalid_keys)}")
    print(f"Unique invalid values: {invalid_keys.nunique()}")

    return invalid_keys


FOREIGN_KEYS = [
    ("orders", "customer_id", "customers", "customer_id"),
    ("order_items", "order_id", "orders", "order_id"),
    ("order_items", "product_id", "products", "product_id"),
    ("order_items", "seller_id", "sellers", "seller_id"),
    ("order_payments", "order_id", "orders", "order_id"),
    ("order_reviews", "order_id", "orders", "order_id")
]


def validate_foreign_keys(datasets):

    for child_table, child_column, parent_table, parent_column in FOREIGN_KEYS:

        check_foreign_key(
            datasets[child_table],
            child_column,
            datasets[parent_table],
            parent_column
        )


datasets = load_datasets()



pk_results = validate_primary_keys(datasets)
fk_results = validate_foreign_keys(datasets)


def check_data_types(datasets):

    for table_name, df in datasets.items():

        print(f"\n{'=' * 50}")
        print(f"Table: {table_name}")
        print(f"{'=' * 50}")

        print(df.dtypes)





print(pk_results)
print(f"\n{'=' * 60}")
print(fk_results)

check_data_types(datasets)

