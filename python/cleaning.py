
import pandas as pd

from data_loader import BASE_DIR, DATASETS, load_datasets


# Processed data directory
PROCESSED_DIR = BASE_DIR / "dataset" / "processed"


DATE_COLUMNS = {
    "order_items": [
        "shipping_limit_date",
    ],
    "order_reviews": [
        "review_creation_date",
        "review_answer_timestamp",
    ],
    "orders": [
        "order_purchase_timestamp",
        "order_approved_at",
        "order_delivered_carrier_date",
        "order_delivered_customer_date",
        "order_estimated_delivery_date",
    ],
}



def clean_geolocation(df: pd.DataFrame) -> pd.DataFrame:
    """Remove exact duplicate rows from geolocation."""

    initial_rows = len(df)

    cleaned_df = df.drop_duplicates().copy()

    removed_rows = initial_rows - len(cleaned_df)

    print("\n[Geolocation]")
    print(f"Initial rows: {initial_rows:,}")
    print(f"Exact duplicates removed: {removed_rows:,}")
    print(f"Remaining rows: {len(cleaned_df):,}")

    return cleaned_df


def clean_order_reviews(df: pd.DataFrame) -> pd.DataFrame:
    """Convert whitespace-only review comments to missing values."""

    cleaned_df = df.copy()

    comment_columns = [
        "review_comment_title",
        "review_comment_message",
    ]

    print("\n[Order Reviews]")

    for column in comment_columns:

        whitespace_mask = (
            cleaned_df[column]
            .astype("string")
            .str.fullmatch(r"\s*", na=False)
        )

        converted_count = int(whitespace_mask.sum())

        cleaned_df.loc[whitespace_mask, column] = pd.NA

        print(
            f"{column}: "
            f"{converted_count:,} values converted to NaN"
        )

    return cleaned_df



def clean_date_columns(df: pd.DataFrame, table_name: str) -> pd.DataFrame:
    """Convert date columns to datetime."""

    cleaned_df = df.copy()

    print(f"\n[{table_name} - Date Conversion]")

    for column in DATE_COLUMNS[table_name]:

        original_values = cleaned_df[column]

        cleaned_df[column] = pd.to_datetime(
            original_values,
            errors="coerce"
        )

        invalid_count = (
            original_values.notna()
            & cleaned_df[column].isna()
        ).sum()

        print(
            f"{column}: converted to datetime "
            f"| Invalid values: {invalid_count}"
        )

    return cleaned_df


def save_datasets(datasets: dict) -> None:
    """Save all datasets into the processed directory."""

    PROCESSED_DIR.mkdir(parents=True, exist_ok=True)

    for name, df in datasets.items():

        filename = DATASETS[name]
        output_path = PROCESSED_DIR / filename

        df.to_csv(output_path, index=False)

        print(f"Saved {filename}: {len(df):,} rows")


def main():

    datasets = load_datasets()

    datasets["geolocation"] = clean_geolocation(
        datasets["geolocation"]
    )

    datasets["order_reviews"] = clean_order_reviews(
        datasets["order_reviews"]
    )

    for table_name in DATE_COLUMNS:

        datasets[table_name] = clean_date_columns(
            datasets[table_name],
            table_name
        )

    save_datasets(datasets)





if __name__ == "__main__":
    main()
