#!/usr/bin/env python3
"""Summarize Flutter/Dart LCOV coverage per architectural layer."""

from __future__ import annotations

import argparse
import os
import sys
from dataclasses import dataclass, field
from decimal import Decimal
from typing import Iterable, TextIO

LAYERS = ("domain/", "data/", "ui/", "outros")


@dataclass
class LayerStats:
    files: int = 0
    covered: int = 0
    total: int = 0

    @property
    def percent(self) -> Decimal:
        if self.total == 0:
            return Decimal("0")
        return (Decimal(self.covered) * Decimal("100")) / Decimal(self.total)


@dataclass
class _FileRecord:
    da_hits: dict[int, int] = field(default_factory=dict)
    lf: int | None = None
    lh: int | None = None

    def merge_lf_lh(self, lf: int | None, lh: int | None) -> None:
        if lf is not None:
            self.lf = lf if self.lf is None else max(self.lf, lf)
        if lh is not None:
            self.lh = lh if self.lh is None else max(self.lh, lh)

    def counts(self) -> tuple[int, int]:
        if self.da_hits:
            total = len(self.da_hits)
            covered = sum(1 for hits in self.da_hits.values() if hits > 0)
            return covered, total
        return (self.lh or 0), (self.lf or 0)


def normalize_path(path: str) -> str:
    return path.replace("\\", "/").strip()


def classify_layer(path: str) -> str | None:
    normalized = normalize_path(path)
    if normalized.endswith(".g.dart"):
        return None
    if normalized.startswith("lib/domain/") or "/lib/domain/" in normalized:
        return "domain/"
    if normalized.startswith("lib/data/") or "/lib/data/" in normalized:
        return "data/"
    if normalized.startswith("lib/ui/") or "/lib/ui/" in normalized:
        return "ui/"
    return "outros"


def parse_lcov(lines: Iterable[str]) -> dict[str, LayerStats]:
    stats: dict[str, LayerStats] = {layer: LayerStats() for layer in LAYERS}
    records: dict[str, _FileRecord] = {}

    current_sf: str | None = None
    current_da: dict[int, int] = {}
    lf: int | None = None
    lh: int | None = None

    def flush_record() -> None:
        nonlocal current_sf, current_da, lf, lh
        if current_sf is None:
            return
        if classify_layer(current_sf) is not None:
            record = records.setdefault(current_sf, _FileRecord())
            for line_no, hits in current_da.items():
                record.da_hits[line_no] = record.da_hits.get(line_no, 0) + hits
            record.merge_lf_lh(lf, lh)
        current_sf = None
        current_da = {}
        lf = None
        lh = None

    for raw_line in lines:
        line = raw_line.strip()
        if not line:
            continue
        if line.startswith("SF:"):
            flush_record()
            current_sf = normalize_path(line[3:])
        elif line.startswith("DA:"):
            payload = line[3:].split(",")
            if len(payload) >= 2:
                try:
                    line_no = int(payload[0])
                    hits = int(payload[1])
                except ValueError:
                    continue
                current_da[line_no] = current_da.get(line_no, 0) + hits
        elif line.startswith("LF:"):
            try:
                lf = int(line[3:])
            except ValueError:
                lf = None
        elif line.startswith("LH:"):
            try:
                lh = int(line[3:])
            except ValueError:
                lh = None
        elif line == "end_of_record":
            flush_record()

    flush_record()

    for path, record in records.items():
        layer = classify_layer(path)
        if layer is None:
            continue
        covered, total = record.counts()
        entry = stats[layer]
        entry.files += 1
        entry.covered += covered
        entry.total += total

    return stats


def total_stats(stats: dict[str, LayerStats]) -> LayerStats:
    total = LayerStats()
    for layer in LAYERS:
        entry = stats[layer]
        total.files += entry.files
        total.covered += entry.covered
        total.total += entry.total
    return total


def format_markdown_table(stats: dict[str, LayerStats]) -> str:
    total = total_stats(stats)
    rows = [
        "### Cobertura de Testes (LCOV)",
        "",
        "| Camada | Arquivos | Cobertas | Total | Cobertura |",
        "| :--- | ---: | ---: | ---: | ---: |",
    ]
    for layer in LAYERS:
        entry = stats[layer]
        rows.append(
            f"| `{layer}` | {entry.files} | {entry.covered} | {entry.total} | {entry.percent:.2f}% |"
        )
    rows.append(
        f"| **Total** | **{total.files}** | **{total.covered}** | **{total.total}** | **{total.percent:.2f}%** |"
    )
    return "\n".join(rows) + "\n"


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="Resumo de cobertura LCOV por camada arquitetural."
    )
    parser.add_argument(
        "--input",
        default="coverage/lcov.info",
        help="Caminho para o arquivo lcov.info (padrao: coverage/lcov.info).",
    )
    parser.add_argument(
        "--github-step-summary",
        default=None,
        help="Arquivo opcional para anexar a tabela Markdown (ex.: $GITHUB_STEP_SUMMARY).",
    )
    parser.add_argument(
        "--min-coverage",
        type=float,
        default=None,
        help="Cobertura total minima em porcentagem; sai com codigo 1 se ficar abaixo.",
    )
    return parser


def main(
    argv: list[str] | None = None,
    stdout: TextIO | None = None,
    stderr: TextIO | None = None,
) -> int:
    out = stdout if stdout is not None else sys.stdout
    err = stderr if stderr is not None else sys.stderr
    args = build_parser().parse_args(argv)

    if not os.path.isfile(args.input):
        err.write(f"Erro: arquivo LCOV nao encontrado: {args.input}\n")
        return 1

    with open(args.input, "r", encoding="utf-8") as handle:
        stats = parse_lcov(handle)

    table = format_markdown_table(stats)
    out.write(table)

    if args.github_step_summary:
        with open(args.github_step_summary, "a", encoding="utf-8") as summary_handle:
            summary_handle.write(table)
            summary_handle.write("\n")

    if args.min_coverage is not None:
        total = total_stats(stats)
        min_cov = Decimal(str(args.min_coverage))
        below_threshold = (
            Decimal("0") < min_cov
            if total.total == 0
            else Decimal(total.covered) * Decimal("100") < Decimal(total.total) * min_cov
        )
        if below_threshold:
            err.write(
                f"Erro: cobertura total {total.percent:.2f}% abaixo do minimo exigido ({min_cov:.2f}%).\n"
            )
            return 1

    return 0


if __name__ == "__main__":
    sys.exit(main())
