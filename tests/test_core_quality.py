import pytest

from dq.checks import load_checks, run_check

CHECKS = load_checks()


def describe(result) -> str:
    sample = "\n".join(f"  {row}" for row in result.sample)
    ratio = f" ({result.ratio:.3%} of {result.total:,})" if result.ratio is not None else ""
    return f"{result.check.id}: {result.violations:,} violating rows{ratio}\n{sample}"


@pytest.mark.parametrize("check", [c for c in CHECKS if c.severity == "error"], ids=lambda c: c.id)
def test_error_checks_return_no_rows(conn, check):
    result = run_check(conn, check, "core")
    assert result.violations == 0, describe(result)


@pytest.mark.parametrize("check", [c for c in CHECKS if c.severity == "warn"], ids=lambda c: c.id)
def test_warn_checks_stay_below_threshold(conn, check):
    result = run_check(conn, check, "core")
    assert result.passed, describe(result) + f"\nallowed ratio: {check.max_ratio:.3%}"
