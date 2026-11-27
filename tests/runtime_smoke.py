#!/usr/bin/env python3
"""Compare the original APTX runtime with the generated modular bundle.

The test uses a deterministic, local Roblox API mock. It never performs a
network request: game:HttpGet returns an empty module, matching the fallback
path of the library.
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.dont_write_bytecode = True
sys.path.insert(0, str(ROOT / "tools"))

import verify  # noqa: E402


def compare(original: Path, bundle: Path) -> None:
    original_api = verify.runtime_inventory(original)
    bundle_api = verify.runtime_inventory(bundle)
    if original_api != bundle_api:
        raise SystemExit(
            "runtime API mismatch:\n"
            f"original: {original_api}\n"
            f"bundle:  {bundle_api}"
        )
    print(
        "runtime API: identical "
        f"({len(original_api['aptx_types'])} APTX keys, "
        f"{len(original_api['config_keys'])} Config methods)"
    )

    original_errors = verify.error_inventory(original)
    bundle_errors = verify.error_inventory(bundle)
    if original_errors != bundle_errors:
        raise SystemExit(
            "runtime error-path mismatch:\n"
            f"original: {original_errors}\n"
            f"bundle:  {bundle_errors}"
        )
    print(f"runtime errors: identical ({len(original_errors)} failure paths)")

    expected_api = json.loads(
        (ROOT / "tests" / "contracts" / "api.json").read_text(encoding="utf-8")
    )
    expected_errors = json.loads(
        (ROOT / "tests" / "contracts" / "errors.json").read_text(encoding="utf-8")
    )
    contract_fields = (
        "aptx_types",
        "config_keys",
        "config_callable",
        "theme_keys",
    )
    for field in contract_fields:
        if bundle_api[field] != expected_api[field]:
            raise SystemExit(
                f"bundle runtime API differs from the v2.5 contract in {field}: "
                f"{bundle_api[field]} != {expected_api[field]}"
            )
    if sorted(bundle_api["aptx_types"]) != expected_api["aptx_keys"]:
        raise SystemExit("bundle runtime API key list differs from the v2.5 contract")
    if bundle_errors != expected_errors:
        raise SystemExit("bundle runtime errors differ from the v2.5 contract")
    print("runtime contract: v2.5 snapshots match")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--original",
        type=Path,
        default=Path("/tmp/APTX-main-v2.5.original.lua"),
        help="original single-file reference used for the direct comparison",
    )
    parser.add_argument(
        "--bundle",
        type=Path,
        default=ROOT / "main.lua",
        help="generated modular bundle",
    )
    args = parser.parse_args()

    if not args.original.is_file():
        raise SystemExit(
            f"original reference not found: {args.original}\n"
            "Pass --original /path/to/main.lua to run the direct comparison."
        )
    if not args.bundle.is_file():
        raise SystemExit(f"generated bundle not found: {args.bundle}")

    compare(args.original, args.bundle)
    print("runtime smoke: PASSED")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
