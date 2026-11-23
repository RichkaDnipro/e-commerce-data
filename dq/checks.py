from dataclasses import dataclass, field
from pathlib import Path

import yaml

from dq.db import CHECKS_DIR


@dataclass(frozen=True)
class Check:
    name: str
    dimension: str
    description: str
    severity: str
    max_ratio: float
    schemas: tuple[str, ...]
    table: str | None = None
    path: Path = field(default=None, compare=False)

    @property
    def id(self) -> str:
        return f"{self.dimension}/{self.name}"

    def sql(self, schema: str) -> str:
        return self.path.read_text(encoding="utf-8").replace("{schema}", schema).rstrip().rstrip(";")


@dataclass(frozen=True)
class Result:
    check: Check
    schema: str
    violations: int
    total: int | None
    sample: list[tuple]

    @property
    def ratio(self) -> float | None:
        return self.violations / self.total if self.total else None

    @property
    def passed(self) -> bool:
        if self.violations == 0:
            return True
        if self.check.severity == "error" or self.ratio is None:
            return False
        return self.ratio <= self.check.max_ratio


def load_checks(registry: Path = CHECKS_DIR / "checks.yml") -> list[Check]:
    spec = yaml.safe_load(registry.read_text(encoding="utf-8"))
    defaults = spec.get("defaults", {})
    checks = []
    for dimension, items in spec["checks"].items():
        for item in items:
            merged = {**defaults, **item}
            path = CHECKS_DIR / dimension / f"{merged['name']}.sql"
            if not path.exists():
                raise FileNotFoundError(path)
            checks.append(Check(
                name=merged["name"],
                dimension=dimension,
                description=merged["description"],
                severity=merged["severity"],
                max_ratio=float(merged["max_ratio"]),
                schemas=tuple(merged["schemas"]),
                table=merged.get("table"),
                path=path,
            ))
    return checks


def run_check(conn, check: Check, schema: str, sample_size: int = 5) -> Result:
    sql = check.sql(schema)
    with conn.cursor() as cur:
        violations = cur.execute(f"SELECT count(*) FROM ({sql}) AS v").fetchone()[0]
        sample = cur.execute(f"SELECT * FROM ({sql}) AS v LIMIT {sample_size}").fetchall() if violations else []
        total = cur.execute(f"SELECT count(*) FROM {schema}.{check.table}").fetchone()[0] if check.table else None
    return Result(check, schema, violations, total, sample)
