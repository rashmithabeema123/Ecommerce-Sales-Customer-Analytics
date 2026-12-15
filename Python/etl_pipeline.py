
"""
E-Commerce Sales & Customer Analytics
Olist E-Commerce ETL Pipeline

Purpose:
Extract, transform, validate and load e-commerce data.

Source: Data/Raw
Destination: Testing/ETL_Output
Logs: Testing/ETL_Logs
"""

import pandas as pd
import numpy as np
import logging
import time

from pathlib import Path
from datetime import datetime


# Project paths

project_path = Path(__file__).resolve().parent.parent

raw_data_path = project_path / "Data" / "Raw"

processed_data_path = project_path / "Data" / "Processed"

documentation_path = project_path / "Documentation"

testing_path = project_path / "Testing"

etl_output_path = testing_path / "ETL_Output"

log_path = testing_path / "ETL_Logs"

etl_output_path.mkdir(parents=True, exist_ok=True)

log_path.mkdir(parents=True, exist_ok=True)

expected_datasets = ['olist_customers_dataset', 'olist_geolocation_dataset', 'olist_order_items_dataset', 'olist_order_payments_dataset', 'olist_order_reviews_dataset', 'olist_orders_dataset', 'olist_products_dataset', 'olist_sellers_dataset', 'product_category_name_translation']

etl_config = {'pipeline_name': 'Olist_Ecommerce_ETL', 'pipeline_version': '1.0', 'source_format': 'CSV', 'output_format': 'CSV', 'encoding': 'utf-8', 'expected_dataset_count': 9, 'financial_tolerance': 0.005, 'preserve_raw_data': True, 'stop_on_validation_failure': True}





# Configure logging

log_file = log_path / (
    f"ETL_{datetime.now():%Y%m%d_%H%M%S_%f}.log"
)

logger = logging.getLogger("Olist_Ecommerce_ETL")

logger.setLevel(logging.INFO)

logger.propagate = False

formatter = logging.Formatter(
    "%(asctime)s | %(levelname)s | %(message)s"
)

file_handler = logging.FileHandler(
    log_file,
    encoding="utf-8"
)

file_handler.setFormatter(formatter)

console_handler = logging.StreamHandler()

console_handler.setFormatter(formatter)

logger.addHandler(file_handler)

logger.addHandler(console_handler)



def extract_dataset(dataset_name, source_path):

    file_path = source_path / f"{dataset_name}.csv"

    if not file_path.is_file():
        raise FileNotFoundError(
            f"Source file not found: {file_path}"
        )

    df = pd.read_csv(
        file_path,
        encoding=etl_config["encoding"]
    )

    if df.empty:
        raise ValueError(
            f"Empty dataset: {dataset_name}"
        )

    return df

def extract_all_datasets(dataset_names, source_path):

    datasets = {}
    extraction_log = []

    for name in dataset_names:

        start_time = time.perf_counter()

        df = extract_dataset(name, source_path)

        datasets[name] = df

        extraction_log.append({
            "Dataset": name,
            "Rows_Extracted": len(df),
            "Columns_Extracted": df.shape[1],
            "Extraction_Time_Seconds": round(
                time.perf_counter() - start_time, 3
            ),
            "Extraction_Status": "Success"
        })

        print(f"Extracted: {name}")

    return datasets, pd.DataFrame(extraction_log)

def transform_dataset(df, dataset_name):

    df = df.copy()

    # 1. Standardize column names

    df.columns = (
        df.columns.str.strip()
        .str.lower()
        .str.replace(" ", "_")
    )

    df = df.rename(columns={
        "product_name_lenght": "product_name_length",
        "product_description_lenght": "product_description_length"
    })

    # 2. Correct data types

    for col in df.columns:

        if (
            "date" in col
            or "timestamp" in col
            or col == "order_approved_at"
        ):

            df[col] = pd.to_datetime(
                df[col], errors="coerce"
            )

        elif "zip_code_prefix" in col:

            df[col] = (
                df[col].astype("string")
                .str.strip()
                .str.replace(r"\.0$", "", regex=True)
                .str.zfill(5)
            )

        elif col.endswith("_id") and col != "order_item_id":

            df[col] = df[col].astype("string")

    # 3. Remove geolocation duplicates

    if dataset_name == "olist_geolocation_dataset":

        df = df.drop_duplicates().reset_index(drop=True)

    # 4. Handle missing product categories

    if dataset_name == "olist_products_dataset":

        df["product_category_name"] = (
            df["product_category_name"].fillna("unknown")
        )

    # 5. Correct category translations

    if dataset_name == "product_category_name_translation":

        additional_translations = pd.DataFrame({
            "product_category_name": [
                "unknown",
                "pc_gamer",
                "portateis_cozinha_e_preparadores_de_alimentos"
            ],
            "product_category_name_english": [
                "unknown",
                "gaming_pc",
                "portable_kitchen_and_food_preparation_appliances"
            ]
        })

        df = pd.concat(
            [df, additional_translations],
            ignore_index=True
        )

        df = df.drop_duplicates(
            subset=["product_category_name"],
            keep="first"
        )

    # 6. Flag order date inconsistencies

    if dataset_name == "olist_orders_dataset":

        date_rules = [
            df["order_approved_at"] <
            df["order_purchase_timestamp"],

            df["order_delivered_carrier_date"] <
            df["order_approved_at"],

            df["order_delivered_customer_date"] <
            df["order_delivered_carrier_date"],

            df["order_delivered_customer_date"] <
            df["order_purchase_timestamp"],

            df["order_estimated_delivery_date"] <
            df["order_purchase_timestamp"],

            (
                df["order_status"] == "delivered"
            ) & (
                df["order_delivered_customer_date"].isna()
            )
        ]

        df["date_quality_flag"] = "Valid"

        for condition in date_rules:

            df.loc[
                condition.fillna(False),
                "date_quality_flag"
            ] = "Needs Review"

    # 7. Standardize categorical values

    categorical_columns = [
        "customer_city",
        "customer_state",
        "seller_city",
        "seller_state",
        "geolocation_city",
        "geolocation_state",
        "order_status",
        "payment_type",
        "product_category_name",
        "product_category_name_english"
    ]

    for col in categorical_columns:

        if col in df.columns:

            df[col] = df[col].astype("string").str.strip()

            if col.endswith("_state"):

                df[col] = df[col].str.upper()

            else:

                df[col] = df[col].str.lower()

    return df

def transform_all_datasets(datasets):

    transformed = {}
    transformation_log = []

    for name, df in datasets.items():

        start_time = time.perf_counter()

        cleaned_df = transform_dataset(df, name)

        if not isinstance(cleaned_df, pd.DataFrame):

            raise TypeError(
                f"Invalid transformation output: {name}"
            )

        transformed[name] = cleaned_df

        transformation_log.append({
            "Dataset": name,
            "Rows_Before": len(df),
            "Rows_After": len(cleaned_df),
            "Columns_Before": df.shape[1],
            "Columns_After": cleaned_df.shape[1],
            "Row_Difference": len(cleaned_df) - len(df),
            "Missing_Before": df.isna().sum().sum(),
            "Missing_After": cleaned_df.isna().sum().sum(),
            "Transformation_Time_Seconds": round(
                time.perf_counter() - start_time, 3
            ),
            "Transformation_Status": "Success"
        })

        print(f"Transformed: {name}")

    return transformed, pd.DataFrame(transformation_log)

def validate_primary_keys(datasets):

    key_rules = {
        "olist_customers_dataset": ["customer_id"],
        "olist_orders_dataset": ["order_id"],
        "olist_products_dataset": ["product_id"],
        "olist_sellers_dataset": ["seller_id"],
        "olist_order_items_dataset": [
            "order_id", "order_item_id"
        ],
        "olist_order_payments_dataset": [
            "order_id", "payment_sequential"
        ],
        "product_category_name_translation": [
            "product_category_name"
        ]
    }

    results = []

    for name, keys in key_rules.items():

        df = datasets[name]

        duplicates = df.duplicated(subset=keys).sum()

        missing = df[keys].isna().any(axis=1).sum()

        results.append({
            "Dataset": name,
            "Key_Columns": ", ".join(keys),
            "Duplicate_Keys": duplicates,
            "Missing_Keys": missing,
            "Status": (
                "Passed"
                if duplicates == 0 and missing == 0
                else "Failed"
            )
        })

    return pd.DataFrame(results)

def validate_foreign_keys(datasets):

    relationships = [
        (
            "olist_orders_dataset", "customer_id",
            "olist_customers_dataset", "customer_id"
        ),
        (
            "olist_order_items_dataset", "order_id",
            "olist_orders_dataset", "order_id"
        ),
        (
            "olist_order_items_dataset", "product_id",
            "olist_products_dataset", "product_id"
        ),
        (
            "olist_order_items_dataset", "seller_id",
            "olist_sellers_dataset", "seller_id"
        ),
        (
            "olist_order_payments_dataset", "order_id",
            "olist_orders_dataset", "order_id"
        ),
        (
            "olist_order_reviews_dataset", "order_id",
            "olist_orders_dataset", "order_id"
        ),
        (
            "olist_products_dataset", "product_category_name",
            "product_category_name_translation",
            "product_category_name"
        )
    ]

    results = []

    for child, fk, parent, pk in relationships:

        child_values = datasets[child][fk]

        parent_values = datasets[parent][pk].dropna()

        missing = child_values.isna().sum()

        unmatched = (
            child_values.notna()
            & ~child_values.isin(parent_values)
        ).sum()

        results.append({
            "Child_Dataset": child,
            "Foreign_Key": fk,
            "Parent_Dataset": parent,
            "Unmatched_Records": unmatched,
            "Missing_Keys": missing,
            "Status": (
                "Passed"
                if unmatched == 0 and missing == 0
                else "Failed"
            )
        })

    return pd.DataFrame(results)

def validate_duplicates(datasets):

    results = []

    for name, df in datasets.items():

        duplicates = df.duplicated().sum()

        results.append({
            "Dataset": name,
            "Total_Records": len(df),
            "Duplicate_Records": duplicates,
            "Status": (
                "Passed"
                if duplicates == 0
                else "Failed"
            )
        })

    return pd.DataFrame(results)

def validate_financial_integrity(raw, transformed):

    financial_rules = [
        (
            "Total Product Price",
            "olist_order_items_dataset",
            "price"
        ),
        (
            "Total Freight Value",
            "olist_order_items_dataset",
            "freight_value"
        ),
        (
            "Total Payment Value",
            "olist_order_payments_dataset",
            "payment_value"
        )
    ]

    results = []

    for metric, dataset, column in financial_rules:

        before = raw[dataset][column].sum()

        after = transformed[dataset][column].sum()

        matched = np.isclose(
            before,
            after,
            rtol=0,
            atol=etl_config["financial_tolerance"]
        )

        results.append({
            "Metric": metric,
            "Before_Transformation": round(before, 2),
            "After_Transformation": round(after, 2),
            "Difference": round(after - before, 2),
            "Status": (
                "Passed" if matched else "Failed"
            )
        })

    return pd.DataFrame(results)

def validate_business_rules(datasets):

    items = datasets["olist_order_items_dataset"]

    payments = datasets["olist_order_payments_dataset"]

    reviews = datasets["olist_order_reviews_dataset"]

    products = datasets["olist_products_dataset"]

    orders = datasets["olist_orders_dataset"]

    rules = {
        "Non-positive product prices":
            (items["price"] <= 0).sum(),

        "Negative freight values":
            (items["freight_value"] < 0).sum(),

        "Negative payment values":
            (payments["payment_value"] < 0).sum(),

        "Zero payment values":
            (payments["payment_value"] == 0).sum(),

        "Non-positive payment installments":
            (payments["payment_installments"] <= 0).sum(),

        "Invalid review scores":
            (~reviews["review_score"].between(1, 5)).sum(),

        "Missing product categories":
            products["product_category_name"].isna().sum(),

        "Order date inconsistencies":
            orders["date_quality_flag"].eq(
                "Needs Review"
            ).sum()
    }

    results = []

    for rule, count in rules.items():

        results.append({
            "Business_Rule": rule,
            "Affected_Records": count,
            "Status": (
                "Passed"
                if count == 0
                else "Needs Review"
            )
        })

    return pd.DataFrame(results)

def validate_all_datasets(raw, transformed):

    reports = {
        "Primary_Key_Validation":
            validate_primary_keys(transformed),

        "Foreign_Key_Validation":
            validate_foreign_keys(transformed),

        "Duplicate_Validation":
            validate_duplicates(transformed),

        "Financial_Validation":
            validate_financial_integrity(
                raw, transformed
            ),

        "Business_Rule_Validation":
            validate_business_rules(transformed)
    }

    summary = []

    for name, report in reports.items():

        summary.append({
            "Validation_Type": name,
            "Total_Checks": len(report),
            "Passed": report["Status"].eq("Passed").sum(),
            "Failed": report["Status"].eq("Failed").sum(),
            "Needs_Review": report["Status"].eq(
                "Needs Review"
            ).sum()
        })

    return reports, pd.DataFrame(summary)

def load_dataset(df, dataset_name, output_path):

    output_path.mkdir(
        parents=True,
        exist_ok=True
    )

    file_path = (
        output_path / f"{dataset_name}_cleaned.csv"
    )

    df.to_csv(
        file_path,
        index=False,
        encoding=etl_config["encoding"]
    )

    return file_path

def load_all_datasets(
    datasets, output_path, validation_summary
):

    if validation_summary["Failed"].sum() > 0:

        raise ValueError(
            "Loading blocked due to validation failures"
        )

    loading_log = []

    for name, df in datasets.items():

        start_time = time.perf_counter()

        file_path = load_dataset(
            df, name, output_path
        )

        loading_log.append({
            "Dataset": name,
            "File_Name": file_path.name,
            "Rows_Loaded": len(df),
            "Columns_Loaded": df.shape[1],
            "File_Size_MB": round(
                file_path.stat().st_size / (1024 ** 2),
                2
            ),
            "Loading_Time_Seconds": round(
                time.perf_counter() - start_time, 3
            ),
            "Loading_Status": "Success"
        })

        print(f"Loaded: {name}")

    return pd.DataFrame(loading_log)

def validate_loaded_datasets(datasets, output_path):

    results = []

    for name, original_df in datasets.items():

        file_path = (
            output_path / f"{name}_cleaned.csv"
        )

        if not file_path.is_file():

            raise FileNotFoundError(
                f"Output file missing: {file_path}"
            )

        dtype_mapping = {
            col: "string"
            for col in original_df.columns
            if "zip_code_prefix" in col
            or (
                col.endswith("_id")
                and col != "order_item_id"
            )
        }

        loaded_df = pd.read_csv(
            file_path,
            dtype=dtype_mapping,
            encoding=etl_config["encoding"]
        )

        row_match = (
            len(original_df) == len(loaded_df)
        )

        column_match = (
            original_df.columns.tolist()
            == loaded_df.columns.tolist()
        )

        results.append({
            "Dataset": name,
            "Expected_Rows": len(original_df),
            "Loaded_Rows": len(loaded_df),
            "Expected_Columns": original_df.shape[1],
            "Loaded_Columns": loaded_df.shape[1],
            "Row_Count_Match": row_match,
            "Column_Names_Match": column_match,
            "Status": (
                "Passed"
                if row_match and column_match
                else "Failed"
            )
        })

    return pd.DataFrame(results)

def log_execution_summary(stage_name, summary_df):

    logger.info(f"{stage_name} summary started")

    for record in summary_df.to_dict("records"):

        logger.info(f"{stage_name} | {record}")

    logger.info(f"{stage_name} summary completed")

class ETLPipelineError(Exception):

    pass

def execute_stage(stage_name, function, *args, **kwargs):

    start_time = time.perf_counter()

    logger.info(f"{stage_name} started")

    try:

        result = function(*args, **kwargs)

        duration = round(
            time.perf_counter() - start_time, 3
        )

        logger.info(
            f"{stage_name} completed in {duration} seconds"
        )

        return result

    except Exception as error:

        logger.exception(
            f"{stage_name} failed: {error}"
        )

        raise ETLPipelineError(
            f"{stage_name} failed"
        ) from error

def enforce_validation_checkpoint(summary_df):

    failures = int(summary_df["Failed"].sum())

    reviews = int(summary_df["Needs_Review"].sum())

    if failures > 0:

        logger.error(
            f"Critical validation failures: {failures}"
        )

        raise ETLPipelineError(
            "Pipeline stopped due to validation failures"
        )

    if reviews > 0:

        logger.warning(
            f"Business rule checks needing review: {reviews}"
        )

    logger.info("Validation checkpoint passed")

    return True

def generate_pipeline_summary(
    start_time,
    end_time,
    duration,
    extraction,
    transformation,
    validation,
    loading,
    output_validation
):

    summary = {
        "Pipeline_Name": etl_config["pipeline_name"],
        "Pipeline_Version": etl_config["pipeline_version"],
        "Execution_Start": start_time,
        "Execution_End": end_time,
        "Execution_Time_Seconds": round(duration, 3),
        "Datasets_Extracted": len(extraction),
        "Datasets_Transformed": len(transformation),
        "Datasets_Loaded": len(loading),
        "Total_Raw_Records": extraction[
            "Rows_Extracted"
        ].sum(),
        "Total_Loaded_Records": loading[
            "Rows_Loaded"
        ].sum(),
        "Validation_Checks": validation[
            "Total_Checks"
        ].sum(),
        "Validation_Passed": validation[
            "Passed"
        ].sum(),
        "Critical_Failures": validation[
            "Failed"
        ].sum(),
        "Checks_Needing_Review": validation[
            "Needs_Review"
        ].sum(),
        "Loading_Validation_Passed": output_validation[
            "Status"
        ].eq("Passed").sum(),
        "Pipeline_Status": "Success"
    }

    return pd.DataFrame(
        list(summary.items()),
        columns=["Metric", "Value"]
    )

def enforce_output_checkpoint(summary_df):

    expected_count = etl_config[
        "expected_dataset_count"
    ]

    if (
        len(summary_df) != expected_count
        or not summary_df["Status"].eq("Passed").all()
    ):

        logger.error("Output verification failed")

        raise ETLPipelineError(
            "Pipeline output verification failed"
        )

    logger.info("All output verification checks passed")

    return True

def run_etl_pipeline():

    start_time = datetime.now()

    timer = time.perf_counter()

    logger.info("=" * 60)

    logger.info("ETL pipeline execution started")

    try:

        # Stage 1: Extract

        raw, extraction = execute_stage(
            "Data Extraction",
            extract_all_datasets,
            expected_datasets,
            raw_data_path
        )

        log_execution_summary(
            "Extraction", extraction
        )

        # Stage 2: Transform

        transformed, transformation = execute_stage(
            "Data Transformation",
            transform_all_datasets,
            raw
        )

        log_execution_summary(
            "Transformation", transformation
        )

        # Stage 3: Validate

        reports, validation = execute_stage(
            "Data Quality Validation",
            validate_all_datasets,
            raw,
            transformed
        )

        log_execution_summary(
            "Validation", validation
        )

        enforce_validation_checkpoint(validation)

        # Stage 4: Load

        loading = execute_stage(
            "Data Loading",
            load_all_datasets,
            transformed,
            etl_output_path,
            validation
        )

        log_execution_summary(
            "Loading", loading
        )

        # Stage 5: Verify exported files

        output_validation = execute_stage(
            "Output Verification",
            validate_loaded_datasets,
            transformed,
            etl_output_path
        )

        log_execution_summary(
            "Output Validation",
            output_validation
        )

        enforce_output_checkpoint(
            output_validation
        )

        # Stage 6: Generate execution summary

        end_time = datetime.now()

        duration = time.perf_counter() - timer

        pipeline_summary = generate_pipeline_summary(
            start_time,
            end_time,
            duration,
            extraction,
            transformation,
            validation,
            loading,
            output_validation
        )

        log_execution_summary(
            "Pipeline Summary",
            pipeline_summary
        )

        logger.info(
            "ETL pipeline completed successfully"
        )

        logger.info("=" * 60)

        return {
            "raw_datasets": raw,
            "transformed_datasets": transformed,
            "extraction_summary": extraction,
            "transformation_summary": transformation,
            "validation_reports": reports,
            "validation_summary": validation,
            "loading_summary": loading,
            "loading_validation": output_validation,
            "pipeline_summary": pipeline_summary
        }

    except Exception as error:

        logger.exception(
            f"ETL pipeline failed: {error}"
        )

        raise



# Main execution entry point

if __name__ == "__main__":

    results = run_etl_pipeline()

    print("\nETL EXECUTION SUMMARY")

    print(
        results["pipeline_summary"].to_string(
            index=False
        )
    )

    print("\nETL pipeline completed successfully")

    print("Output location:", etl_output_path)

    print("Log location:", log_file)

