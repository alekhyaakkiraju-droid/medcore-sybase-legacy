#!/usr/bin/env python3
"""Unit tests for scripts/lint_sybase.py (stdlib unittest)."""
from __future__ import annotations

import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "scripts"))

from lint_sybase import (  # noqa: E402
    PROHIBITED_KEYWORDS,
    REQUIRED_PATTERNS,
    format_matrix,
    lint_directory,
    scan_file,
)


def make_fixture_dir(base: Path) -> Path:
    d = base / "medcore-sybase-legacy"
    d.mkdir()
    (d / "01_schema.sql").write_text(
        "CREATE TABLE t (notes text NULL, ssn varbinary(256) NULL)\nGO\n"
    )
    (d / "02_stored_procedures.sql").write_text(
        """
        CREATE PROCEDURE sp_test AS
        BEGIN
            IF @@error <> 0 BEGIN RAISERROR 50001 'fail' END
            SET @id = @@identity
            SET ROWCOUNT 1
            WHILE @@sqlstatus = 0 BEGIN END
            SET @d = CONVERT(datetime, CONVERT(varchar(10), getdate(), 101))
            SET @d2 = CONVERT(datetime, '01/01/2024')
        END
        GO
        """
    )
    (d / "03_triggers.sql").write_text(
        "CREATE TRIGGER trg_t ON t FOR UPDATE AS BEGIN IF @@error <> 0 END\nGO\n"
    )
    (d / "04_views.sql").write_text("CREATE VIEW vw_t AS SELECT 1 AS x\nGO\n")
    return d


class TestLintSybase(unittest.TestCase):
    def test_scan_file_detects_prohibited_top(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            bad = Path(tmp) / "bad.sql"
            bad.write_text("SELECT TOP 10 * FROM claims\n")
            result = scan_file(bad)
            self.assertTrue(any("SELECT TOP" in v for v in result.violations))

    def test_scan_file_counts_patterns(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            sql_dir = make_fixture_dir(Path(tmp))
            result = scan_file(sql_dir / "02_stored_procedures.sql")
            self.assertGreaterEqual(result.pattern_counts["@@error"], 1)
            self.assertGreaterEqual(result.pattern_counts["@@identity"], 1)
            self.assertGreaterEqual(result.pattern_counts["CONVERT dates"], 2)

    def test_lint_directory_passes_fixture(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            sql_dir = make_fixture_dir(Path(tmp))
            results, aggregate, errors = lint_directory(sql_dir)
            self.assertEqual(len(results), 4)
            self.assertEqual(errors, [])
            self.assertGreaterEqual(aggregate["@@error"], 1)

    def test_lint_directory_fails_missing_patterns(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            d = Path(tmp) / "empty"
            d.mkdir()
            for name in (
                "01_schema.sql",
                "02_stored_procedures.sql",
                "03_triggers.sql",
                "04_views.sql",
            ):
                (d / name).write_text("-- empty\n")
            _, _, errors = lint_directory(d)
            self.assertTrue(any("Pattern coverage" in e for e in errors))

    def test_format_matrix_includes_all_patterns(self) -> None:
        agg = {k: v for k, (_, v) in REQUIRED_PATTERNS.items()}
        text = format_matrix(agg)
        for name in REQUIRED_PATTERNS:
            self.assertIn(name, text)

    def test_prohibited_list_not_empty(self) -> None:
        self.assertGreaterEqual(len(PROHIBITED_KEYWORDS), 5)


if __name__ == "__main__":
    unittest.main()
