#!/usr/bin/env python3
"""Generate offline Flatpak sources JSON from pubspec.lock (stdlib only)."""

from __future__ import annotations

import argparse
import json
from pathlib import Path
import sys

PUB_DEV_URL = "https://pub.dev"
REPO_ROOT = Path(__file__).resolve().parent.parent
DEFAULT_LOCKFILE = REPO_ROOT / "pubspec.lock"
DEFAULT_OUTPUT = REPO_ROOT / "linux" / "flatpak" / "pubspec-sources.json"


def _strip_quotes(value: str) -> str:
    value = value.strip()
    if len(value) >= 2 and value[0] == value[-1] and value[0] in {'"', "'"}:
        return value[1:-1]
    return value


def _split_kv(line: str) -> tuple[str, str]:
    key, sep, value = line.partition(":")
    if not sep:
        raise ValueError(f"Expected 'key: value' entry, got: {line!r}")
    return key.strip(), _strip_quotes(value)


def parse_pubspec_lock(lockfile_path: Path) -> list[dict[str, str]]:
    """Parse hosted pub.dev packages from the standard pubspec.lock YAML format."""
    if not lockfile_path.is_file():
        raise FileNotFoundError(f"Lockfile not found: {lockfile_path}")

    lines = lockfile_path.read_text(encoding="utf-8").splitlines()
    in_packages = False
    in_description = False
    current: dict[str, object] | None = None
    packages: list[dict[str, object]] = []

    def flush_current() -> None:
        nonlocal current
        if current is not None:
            packages.append(current)
            current = None

    for raw_line in lines:
        stripped = raw_line.strip()
        if not stripped or stripped.startswith("#"):
            continue

        indent = len(raw_line) - len(raw_line.lstrip(" "))

        if indent == 0:
            if in_packages:
                flush_current()
                break
            if stripped == "packages:":
                in_packages = True
            continue

        if not in_packages:
            continue

        if indent == 2:
            flush_current()
            in_description = False
            key, _ = _split_kv(stripped)
            current = {"_key": key, "description": {}}
        elif indent == 4 and current is not None:
            key, value = _split_kv(stripped)
            if key == "description":
                in_description = True
                if value:
                    current["description"] = value
            else:
                in_description = False
                current[key] = value
        elif indent == 6 and current is not None and in_description:
            desc = current.get("description")
            if isinstance(desc, dict):
                key, value = _split_kv(stripped)
                desc[key] = value

    flush_current()

    hosted_packages: list[dict[str, str]] = []
    for pkg in packages:
        if pkg.get("source") != "hosted":
            continue
        desc = pkg.get("description")
        if not isinstance(desc, dict):
            continue
        if desc.get("url") != PUB_DEV_URL:
            continue

        name = desc.get("name") or pkg.get("_key")
        version = pkg.get("version")
        sha256 = desc.get("sha256")
        if not isinstance(name, str) or not name:
            raise ValueError(f"Missing package name in entry: {pkg!r}")
        if not isinstance(version, str) or not version:
            raise ValueError(f"Missing version for package {name!r}")
        if not isinstance(sha256, str) or not sha256:
            raise ValueError(f"Missing sha256 for package {name!r} ({version})")

        hosted_packages.append(
            {
                "name": name,
                "version": version,
                "sha256": sha256,
            }
        )

    hosted_packages.sort(key=lambda item: (item["name"], item["version"]))
    return hosted_packages


def build_sources(packages: list[dict[str, str]]) -> list[dict[str, object]]:
    """Build Flatpak archive and hash-file inline sources for each package."""
    sources: list[dict[str, object]] = []
    for pkg in packages:
        name = pkg["name"]
        version = pkg["version"]
        sha256 = pkg["sha256"]
        pkg_dir = f"{name}-{version}"
        sources.append(
            {
                "type": "archive",
                "url": f"https://pub.dev/api/archives/{pkg_dir}.tar.gz",
                "sha256": sha256,
                "strip-components": 0,
                "dest": f".pub-cache/hosted/pub.dev/{pkg_dir}",
            }
        )
        sources.append(
            {
                "type": "inline",
                "contents": sha256,
                "dest": ".pub-cache/hosted-hashes/pub.dev",
                "dest-filename": f"{pkg_dir}.sha256",
            }
        )
    return sources


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Generate linux/flatpak/pubspec-sources.json from pubspec.lock."
    )
    parser.add_argument(
        "--lockfile",
        type=Path,
        default=DEFAULT_LOCKFILE,
        help="Path to pubspec.lock (default: repo root pubspec.lock)",
    )
    parser.add_argument(
        "--output",
        type=Path,
        default=DEFAULT_OUTPUT,
        help="Path to output JSON file (default: linux/flatpak/pubspec-sources.json)",
    )
    parser.add_argument(
        "--check",
        action="store_true",
        help="Verify that the output file is up to date without modifying it.",
    )
    args = parser.parse_args()

    packages = parse_pubspec_lock(args.lockfile)
    sources = build_sources(packages)
    rendered = json.dumps(sources, indent=2) + "\n"

    if args.check:
        if not args.output.is_file():
            print(
                f"ERROR: {args.output} does not exist. "
                "Run: python3 scripts/generate-flathub-sources.py",
                file=sys.stderr,
            )
            return 1
        current = args.output.read_text(encoding="utf-8")
        if current != rendered:
            print(
                f"ERROR: {args.output} is out of date with {args.lockfile}. "
                "Run: python3 scripts/generate-flathub-sources.py",
                file=sys.stderr,
            )
            return 1
        print(
            f"OK: {args.output} is up to date "
            f"({len(packages)} packages, {len(sources)} entries)."
        )
        return 0

    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(rendered, encoding="utf-8")
    print(
        f"Generated {args.output} "
        f"({len(packages)} packages, {len(sources)} entries)."
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
