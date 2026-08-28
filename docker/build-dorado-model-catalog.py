#!/usr/bin/python3
"""Build a fixed Dorado model catalog from the exact source and runtime CLI."""

from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path
import re


MODEL_INFO = re.compile(
    r'ModelInfo\s*\{\s*"([^"]+)"\s*,\s*"([0-9a-f]{64})"', re.MULTILINE
)
MODEL_GROUP = re.compile(r"^([a-z]+) models:$")
MODEL_ITEM = re.compile(r'^\s+- "([^"]+)"$')


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser()
    parser.add_argument("--models-cpp", type=Path, required=True)
    parser.add_argument("--runtime-list", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    parser.add_argument("--dorado-version", required=True)
    parser.add_argument("--runtime-version", required=True)
    parser.add_argument("--app-release", required=True)
    parser.add_argument("--source-commit", required=True)
    parser.add_argument("--source-archive-url", required=True)
    parser.add_argument("--source-archive-sha256", required=True)
    parser.add_argument("--expected-count", type=int, required=True)
    parser.add_argument("--expected-name-set-sha256", required=True)
    return parser.parse_args()


def source_checksums(path: Path) -> dict[str, str]:
    mapping: dict[str, str] = {}
    for name, checksum in MODEL_INFO.findall(path.read_text()):
        previous = mapping.setdefault(name, checksum)
        if previous != checksum:
            raise SystemExit(f"conflicting checksums for model {name}")
    if not mapping:
        raise SystemExit("no ModelInfo checksums found in models.cpp")
    return mapping


def runtime_models(path: Path) -> list[tuple[str, str]]:
    models: list[tuple[str, str]] = []
    current_type: str | None = None
    for raw_line in path.read_text().splitlines():
        line = raw_line.strip() if not raw_line.startswith("  ") else raw_line
        group = MODEL_GROUP.match(line)
        if group:
            current_type = group.group(1)
            continue
        item = MODEL_ITEM.match(raw_line)
        if item:
            if current_type is None:
                raise SystemExit(f"model appears before a type heading: {item.group(1)}")
            models.append((item.group(1), current_type))
    names = [name for name, _ in models]
    if len(names) != len(set(names)):
        raise SystemExit("runtime catalog contains duplicate model IDs")
    return models


def main() -> int:
    args = parse_args()
    checksums = source_checksums(args.models_cpp)
    runtime = runtime_models(args.runtime_list)
    if len(runtime) != args.expected_count:
        raise SystemExit(
            f"expected {args.expected_count} runtime models, found {len(runtime)}"
        )

    names = sorted(name for name, _ in runtime)
    name_set_sha256 = hashlib.sha256(("\n".join(names) + "\n").encode()).hexdigest()
    if name_set_sha256 != args.expected_name_set_sha256:
        raise SystemExit(
            "runtime model-name set changed: "
            f"expected {args.expected_name_set_sha256}, got {name_set_sha256}"
        )

    entries = []
    for name, model_type in sorted(runtime, key=lambda item: (item[1], item[0])):
        checksum = checksums.get(name)
        if checksum is None:
            raise SystemExit(f"runtime model lacks a source checksum: {name}")
        entries.append(
            {
                "archive_sha256": checksum,
                "expected_archive_bytes": None,
                "id": name,
                "type": model_type,
                "url": (
                    "https://cdn.oxfordnanoportal.com/software/analysis/dorado/"
                    f"{name}.zip"
                ),
            }
        )

    identity_bytes = json.dumps(
        entries, ensure_ascii=True, separators=(",", ":"), sort_keys=True
    ).encode()
    catalog = {
        "app_release": args.app_release,
        "catalog_identity_sha256": hashlib.sha256(identity_bytes).hexdigest(),
        "dorado_runtime_version": args.runtime_version,
        "dorado_version": args.dorado_version,
        "model_count": len(entries),
        "model_name_set_sha256": name_set_sha256,
        "models": entries,
        "resource_license": {
            "archive_source": "official-ont-cdn",
            "automatic_acquisition": "not-provided",
            "separate_model_terms": "not-established-by-authoritative-source",
            "site_reuse": "conditional-on-applicable-ont-authorization",
            "software_license_is_not_asserted_to_cover_model_archives": True,
            "taffish_acquisition": "authorized-local-archive-import-only",
        },
        "schema": "taffish.dorado.model-catalog.v1",
        "source_archive_sha256": args.source_archive_sha256,
        "source_archive_url": args.source_archive_url,
        "source_commit": args.source_commit,
    }
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(catalog, indent=2, sort_keys=True) + "\n")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
