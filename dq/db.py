import os
from pathlib import Path

import psycopg

ROOT = Path(__file__).resolve().parent.parent
SQL_DIR = ROOT / "sql"
CHECKS_DIR = ROOT / "checks"
DATA_DIR = Path(os.environ.get("OLIST_DATA_DIR", ROOT / "data" / "raw"))

DEFAULT_URL = "postgresql://postgres:postgres@localhost:5432/olist"


def connect(autocommit: bool = True) -> psycopg.Connection:
    return psycopg.connect(os.environ.get("DATABASE_URL", DEFAULT_URL), autocommit=autocommit)


def run_sql_file(conn: psycopg.Connection, path: Path) -> None:
    conn.execute(path.read_text(encoding="utf-8"))
