#!/usr/bin/env python3
"""Unit tests for scripts/coverage_summary.py."""

from __future__ import annotations

import io
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import coverage_summary as cs  # noqa: E402


class TestCoverageSummary(unittest.TestCase):
    def _write_temp_lcov(self, content: str) -> str:
        fd, path = tempfile.mkstemp(suffix=".info")
        with os.fdopen(fd, "w", encoding="utf-8") as handle:
            handle.write(content)
        self.addCleanup(lambda: os.path.exists(path) and os.remove(path))
        return path

    def test_layers_exact_counts_and_percentages(self) -> None:
        lcov = "\n".join(
            [
                "SF:lib/domain/models/ticket.dart",
                "LF:10",
                "LH:8",
                "end_of_record",
                "SF:lib\\data\\repositories\\draw_repository.dart",
                "LF:20",
                "LH:10",
                "end_of_record",
                "SF:lib/ui/features/dashboard/view.dart",
                "LF:4",
                "LH:3",
                "end_of_record",
                "SF:lib/app.dart",
                "LF:6",
                "LH:3",
                "end_of_record",
            ]
        )
        stats = cs.parse_lcov(lcov.splitlines())
        self.assertEqual(stats["domain/"].files, 1)
        self.assertEqual(stats["domain/"].covered, 8)
        self.assertEqual(stats["domain/"].total, 10)
        self.assertAlmostEqual(stats["domain/"].percent, 80.0)

        self.assertEqual(stats["data/"].files, 1)
        self.assertEqual(stats["data/"].covered, 10)
        self.assertEqual(stats["data/"].total, 20)
        self.assertAlmostEqual(stats["data/"].percent, 50.0)

        self.assertEqual(stats["ui/"].files, 1)
        self.assertEqual(stats["ui/"].covered, 3)
        self.assertEqual(stats["ui/"].total, 4)
        self.assertAlmostEqual(stats["ui/"].percent, 75.0)

        self.assertEqual(stats["outros"].files, 1)
        self.assertEqual(stats["outros"].covered, 3)
        self.assertEqual(stats["outros"].total, 6)
        self.assertAlmostEqual(stats["outros"].percent, 50.0)

        total = cs.total_stats(stats)
        self.assertEqual(total.files, 4)
        self.assertEqual(total.covered, 24)
        self.assertEqual(total.total, 40)
        self.assertAlmostEqual(total.percent, 60.0)

    def test_ignores_generated_g_dart_files(self) -> None:
        lcov = "\n".join(
            [
                "SF:lib/data/database/app_database.g.dart",
                "LF:500",
                "LH:0",
                "end_of_record",
                "SF:lib/domain/a.dart",
                "LF:10",
                "LH:10",
                "end_of_record",
            ]
        )
        stats = cs.parse_lcov(lcov.splitlines())
        self.assertEqual(stats["data/"].files, 0)
        self.assertEqual(stats["data/"].total, 0)
        self.assertEqual(stats["domain/"].files, 1)
        self.assertAlmostEqual(cs.total_stats(stats).percent, 100.0)

    def test_da_fallback_when_lf_lh_absent(self) -> None:
        lcov = "\n".join(
            [
                "SF:lib/domain/use_cases/check.dart",
                "DA:1,2",
                "DA:2,0",
                "DA:3,1",
                "DA:4,0",
                "end_of_record",
            ]
        )
        stats = cs.parse_lcov(lcov.splitlines())
        self.assertEqual(stats["domain/"].files, 1)
        self.assertEqual(stats["domain/"].total, 4)
        self.assertEqual(stats["domain/"].covered, 2)
        self.assertAlmostEqual(stats["domain/"].percent, 50.0)

    def test_zero_line_record_no_division_by_zero(self) -> None:
        lcov = "\n".join(
            [
                "SF:lib/ui/empty.dart",
                "LF:0",
                "LH:0",
                "end_of_record",
            ]
        )
        stats = cs.parse_lcov(lcov.splitlines())
        self.assertEqual(stats["ui/"].files, 1)
        self.assertEqual(stats["ui/"].percent, 0.0)
        self.assertEqual(cs.total_stats(stats).percent, 0.0)

    def test_github_step_summary_appends_table(self) -> None:
        lcov_path = self._write_temp_lcov(
            "SF:lib/domain/x.dart\nLF:2\nLH:1\nend_of_record\n"
        )
        summary_path = self._write_temp_lcov("HEADER\n")
        stdout = io.StringIO()
        code = cs.main(
            ["--input", lcov_path, "--github-step-summary", summary_path],
            stdout=stdout,
            stderr=io.StringIO(),
        )
        self.assertEqual(code, 0)
        with open(summary_path, "r", encoding="utf-8") as handle:
            content = handle.read()
        self.assertTrue(content.startswith("HEADER\n"))
        self.assertIn("| `domain/` | 1 | 1 | 2 | 50.00% |", content)
        self.assertIn("| **Total** | **1** | **1** | **2** | **50.00%** |", stdout.getvalue())

    def test_min_coverage_pass_and_fail(self) -> None:
        lcov_path = self._write_temp_lcov(
            "SF:lib/domain/x.dart\nLF:10\nLH:7\nend_of_record\n"
        )
        code_pass = cs.main(
            ["--input", lcov_path, "--min-coverage", "70.0"],
            stdout=io.StringIO(),
            stderr=io.StringIO(),
        )
        self.assertEqual(code_pass, 0)

        err = io.StringIO()
        code_fail = cs.main(
            ["--input", lcov_path, "--min-coverage", "70.1"],
            stdout=io.StringIO(),
            stderr=err,
        )
        self.assertEqual(code_fail, 1)
        self.assertIn("70.00%", err.getvalue())

    def test_missing_input_file_returns_nonzero(self) -> None:
        err = io.StringIO()
        code = cs.main(
            ["--input", "/nonexistent/path/lcov.info"],
            stdout=io.StringIO(),
            stderr=err,
        )
        self.assertNotEqual(code, 0)
        self.assertIn("nao encontrado", err.getvalue())

    def test_duplicate_sf_records_merged_without_double_counting(self) -> None:
        lcov = "\n".join(
            [
                "SF:lib/domain/a.dart",
                "DA:1,1",
                "DA:2,0",
                "DA:3,0",
                "LF:3",
                "LH:1",
                "end_of_record",
                "SF:lib\\domain\\a.dart",
                "DA:1,0",
                "DA:2,2",
                "DA:3,0",
                "LF:3",
                "LH:1",
                "end_of_record",
                "SF:lib/data/b.dart",
                "LF:10",
                "LH:4",
                "end_of_record",
                "SF:lib/data/b.dart",
                "LF:10",
                "LH:6",
                "end_of_record",
            ]
        )
        stats = cs.parse_lcov(lcov.splitlines())
        self.assertEqual(stats["domain/"].files, 1)
        self.assertEqual(stats["domain/"].covered, 2)
        self.assertEqual(stats["domain/"].total, 3)

        self.assertEqual(stats["data/"].files, 1)
        self.assertEqual(stats["data/"].covered, 6)
        self.assertEqual(stats["data/"].total, 10)

    def test_absolute_posix_and_windows_paths(self) -> None:
        lcov = "\n".join(
            [
                "SF:/home/user/repo/lib/domain/foo.dart",
                "LF:5",
                "LH:5",
                "end_of_record",
                r"SF:C:\repo\lib\data\bar.dart",
                "LF:10",
                "LH:7",
                "end_of_record",
            ]
        )
        stats = cs.parse_lcov(lcov.splitlines())
        self.assertEqual(stats["domain/"].files, 1)
        self.assertEqual(stats["domain/"].covered, 5)
        self.assertEqual(stats["domain/"].total, 5)
        self.assertEqual(stats["data/"].files, 1)
        self.assertEqual(stats["data/"].covered, 7)
        self.assertEqual(stats["data/"].total, 10)

    def test_min_coverage_float_boundary_57_of_100(self) -> None:
        lcov_path = self._write_temp_lcov(
            "SF:lib/domain/exact.dart\nLF:100\nLH:57\nend_of_record\n"
        )
        code_pass = cs.main(
            ["--input", lcov_path, "--min-coverage", "57.0"],
            stdout=io.StringIO(),
            stderr=io.StringIO(),
        )
        self.assertEqual(code_pass, 0)

        code_fail = cs.main(
            ["--input", lcov_path, "--min-coverage", "57.01"],
            stdout=io.StringIO(),
            stderr=io.StringIO(),
        )
        self.assertEqual(code_fail, 1)


if __name__ == "__main__":
    unittest.main()
