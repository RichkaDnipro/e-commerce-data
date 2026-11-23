import argparse
import sys
from pathlib import Path

from dq.checks import load_checks, run_check
from dq.db import connect


def fmt_count(result) -> str:
    if result is None:
        return "—"
    text = f"{result.violations:,}"
    if result.violations and result.ratio is not None:
        text += f" ({result.ratio:.3%})"
    return text


def build_report(conn) -> tuple[str, bool]:
    lines = [
        "# Data quality report",
        "",
        "| Dimension | Check | Severity | Staging (raw) | Core (clean) | Core status |",
        "|---|---|---|---:|---:|:---:|",
    ]
    all_passed = True
    for check in load_checks():
        staging = run_check(conn, check, "staging") if "staging" in check.schemas else None
        core = run_check(conn, check, "core")
        all_passed &= core.passed
        status = "✅" if core.passed else "❌"
        lines.append(
            f"| {check.dimension} | `{check.name}` | {check.severity} "
            f"| {fmt_count(staging)} | {fmt_count(core)} | {status} |"
        )

    lines += ["", "## Quarantined rows", "", "| Source table | Reason | Rows |", "|---|---|---:|"]
    rows = conn.execute(
        "SELECT source_table, reason, count(*) FROM quarantine.rejects GROUP BY 1, 2 ORDER BY 1, 3 DESC"
    ).fetchall()
    lines += [f"| {table} | {reason} | {count:,} |" for table, reason, count in rows]
    return "\n".join(lines) + "\n", all_passed


def main() -> None:
    parser = argparse.ArgumentParser(description="Run every check against staging and core")
    parser.add_argument("-o", "--output", type=Path, default=Path("reports/dq_report.md"))
    args = parser.parse_args()
    with connect() as conn:
        report, passed = build_report(conn)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(report, encoding="utf-8")
    sys.stdout.reconfigure(encoding="utf-8")
    print(report)
    raise SystemExit(0 if passed else 1)


if __name__ == "__main__":
    main()
