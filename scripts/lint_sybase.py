#!/usr/bin/env python3
"""Lint MedCore Sybase SQL for ASE 15.7 compliance and pattern coverage."""
from __future__ import annotations

import argparse
import re
import sys
from dataclasses import dataclass, field
from pathlib import Path

PROHIBITED_KEYWORDS = [
    (r"\bTRY\b", "TRY/CATCH not supported in target Sybase dialect"),
    (r"\bCATCH\b", "TRY/CATCH not supported in target Sybase dialect"),
    (r"\bSELECT\s+TOP\b", "SELECT TOP is MSSQL-specific; use SET ROWCOUNT"),
    (r"\bDATEFROMPARTS\s*\(", "DATEFROMPARTS is MSSQL-specific"),
    (r"\bSCOPE_IDENTITY\s*\(", "Use @@identity in Sybase ASE"),
    (r"\bOUTPUT\b", "OUTPUT clause is MSSQL-specific"),
    (r"varchar\s*\(\s*max\s*\)", "varchar(max) is MSSQL-specific; use text"),
]

REQUIRED_PATTERNS = {
    "@@error": (r"@@error", 1),
    "@@identity": (r"@@identity", 1),
    "@@sqlstatus": (r"@@sqlstatus", 1),
    "SET ROWCOUNT": (r"SET\s+ROWCOUNT", 1),
    "RAISERROR": (r"RAISERROR\s+\d+", 1),
    "text type": (r"\btext\b", 1),
    "CONVERT dates": (r"CONVERT\s*\(\s*datetime", 2),
}

SQL_GLOB = ("01_schema.sql", "02_stored_procedures.sql", "03_triggers.sql", "04_views.sql")


@dataclass
class LintResult:
    file: str
    violations: list[str] = field(default_factory=list)
    pattern_counts: dict[str, int] = field(default_factory=dict)


def scan_file(path: Path) -> LintResult:
    content = path.read_text(encoding="utf-8")
    result = LintResult(file=str(path))
    for pattern, message in PROHIBITED_KEYWORDS:
        for match in re.finditer(pattern, content, re.IGNORECASE):
            line = content[: match.start()].count("\n") + 1
            result.violations.append(f"{path.name}:{line}: {message}")
    for name, (pattern, _min) in REQUIRED_PATTERNS.items():
        result.pattern_counts[name] = len(re.findall(pattern, content, re.IGNORECASE))
    return result


def lint_directory(sql_dir: Path) -> tuple[list[LintResult], dict[str, int], list[str]]:
    results: list[LintResult] = []
    aggregate: dict[str, int] = {k: 0 for k in REQUIRED_PATTERNS}
    errors: list[str] = []

    for name in SQL_GLOB:
        path = sql_dir / name
        if not path.exists():
            errors.append(f"Missing required SQL file: {path}")
            continue
        r = scan_file(path)
        results.append(r)
        for k, v in r.pattern_counts.items():
            aggregate[k] += v

    for name, (_, minimum) in REQUIRED_PATTERNS.items():
        if aggregate[name] < minimum:
            errors.append(
                f"Pattern coverage: {name} found {aggregate[name]} times (minimum {minimum})"
            )

    for r in results:
        errors.extend(r.violations)

    return results, aggregate, errors


def format_matrix(aggregate: dict[str, int]) -> str:
    lines = ["Pattern coverage matrix:", "-" * 40]
    for name, (_, minimum) in REQUIRED_PATTERNS.items():
        count = aggregate.get(name, 0)
        status = "OK" if count >= minimum else "FAIL"
        lines.append(f"  {name:20} {count:4}  (min {minimum})  [{status}]")
    return "\n".join(lines)


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Lint MedCore Sybase SQL artifacts")
    parser.add_argument(
        "--sql-dir",
        type=Path,
        default=Path(__file__).resolve().parent.parent / "medcore-sybase-legacy",
        help="Directory containing 01-04 SQL files",
    )
    parser.add_argument("--quiet", action="store_true", help="Only print errors")
    args = parser.parse_args(argv)

    _, aggregate, errors = lint_directory(args.sql_dir)

    if not args.quiet:
        print(format_matrix(aggregate))
        print()

    if errors:
        print("Lint FAILED:", file=sys.stderr)
        for e in errors:
            print(f"  {e}", file=sys.stderr)
        return 1

    if not args.quiet:
        print("Lint PASSED: no prohibited keywords; pattern coverage satisfied.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
