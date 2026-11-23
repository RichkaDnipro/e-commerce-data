import argparse
import time

from dq.db import DATA_DIR, SQL_DIR, connect, run_sql_file

SOURCES = {
    "customers": "olist_customers_dataset.csv",
    "geolocation": "olist_geolocation_dataset.csv",
    "sellers": "olist_sellers_dataset.csv",
    "product_categories": "product_category_name_translation.csv",
    "products": "olist_products_dataset.csv",
    "orders": "olist_orders_dataset.csv",
    "order_items": "olist_order_items_dataset.csv",
    "order_payments": "olist_order_payments_dataset.csv",
    "order_reviews": "olist_order_reviews_dataset.csv",
}


def load_staging(conn) -> None:
    run_sql_file(conn, SQL_DIR / "01_staging.sql")
    for table, filename in SOURCES.items():
        path = DATA_DIR / filename
        started = time.perf_counter()
        with conn.cursor() as cur, path.open("rb") as f:
            with cur.copy(f"COPY staging.{table} FROM STDIN WITH (FORMAT csv, HEADER true)") as copy:
                while chunk := f.read(1 << 20):
                    copy.write(chunk)
            rows = cur.execute(f"SELECT count(*) FROM staging.{table}").fetchone()[0]
        print(f"staging.{table:<20} {rows:>9} rows  {time.perf_counter() - started:5.1f}s")


def build_core(conn) -> None:
    for name in ("02_core.sql", "03_transform.sql"):
        started = time.perf_counter()
        run_sql_file(conn, SQL_DIR / name)
        print(f"{name:<28} {time.perf_counter() - started:5.1f}s")


def main() -> None:
    parser = argparse.ArgumentParser(description="Load Olist CSVs into staging and build the core schema")
    parser.add_argument("--staging-only", action="store_true")
    args = parser.parse_args()
    with connect() as conn:
        load_staging(conn)
        if not args.staging_only:
            build_core(conn)


if __name__ == "__main__":
    main()
