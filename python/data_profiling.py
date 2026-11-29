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

def profile_dataset(name, df):
    """Generate a complete profile for one dataset."""

    print(f"\n{'=' * 60}")
    print(f"DATASET: {name.upper()}")
    print(f"{'=' * 60}")

    # 1. Dataset structure
    print("\n[1] STRUCTURE")
    print(f"Rows: {df.shape[0]:,}")
    print(f"Columns: {df.shape[1]:,}")
    print(f"Memory Usage: {df.memory_usage(deep=True).sum() / 1024**2:.2f} MB")

    # 2. Data types
    print("\n[2] DATA TYPES")
    print(df.dtypes)

    # 3. Missing values
    missing_values = df.isnull().sum()

    missing_summary = pd.DataFrame({
        "Missing Count": missing_values,
        "Missing Percentage":(missing_values / len(df)) * 100
    })

    missing_summary = missing_summary[
        missing_summary["Missing Count"] > 0
    ]

    print("\n[3] MISSING VALUES")
    if missing_summary.empty:
        print("No missing values found.")
    else:
        print(missing_summary)

    # 4. Duplicate records
    print("\n[4] DUPLICATES")
    print(f"Duplicate Rows: {df.duplicated().sum():,}")

    # 5. Unique values
    print("\n[5] UNIQUE VALUES")
    print(df.nunique())

        # 6. Dataset Grain
    print("\n[6] DATASET GRAIN")

    grain_info = DATASET_GRAIN.get(name)

    if grain_info:
        print(f"Grain: {grain_info['grain']}")
        print(f"Key: {grain_info['key']}")

def profile_all_datasets():
    """Profile all loaded datasets."""

    datasets = load_datasets()

    for name, df in datasets.items():
        profile_dataset(name, df)


if __name__ == "__main__":
    import pandas as pd
    profile_all_datasets()