#!/usr/bin/env python3
"""Build the single-file APTX Luau library from modular sources.

The generated file has no runtime filesystem/module dependency: every source
module is embedded as a factory and resolved by a tiny internal loader.
"""

from __future__ import annotations

import argparse
import json
import os
import re
import sys
from dataclasses import dataclass
from pathlib import Path
from typing import Iterable

ROOT = Path(__file__).resolve().parents[1]
DEFAULT_CONFIG = ROOT / "tools" / "build.json"
REQUIRE_PATTERN = re.compile(r"""require\s*\(\s*["']([^"']+)["']\s*\)""")


class BuildError(RuntimeError):
    pass


@dataclass(frozen=True)
class Module:
    module_id: str
    path: Path
    source: str
    dependencies: tuple[str, ...]


def load_config(path: Path) -> dict:
    try:
        config = json.loads(path.read_text(encoding="utf-8"))
    except FileNotFoundError as exc:
        raise BuildError(f"Build config not found: {path}") from exc
    except json.JSONDecodeError as exc:
        raise BuildError(f"Invalid JSON in {path}: {exc}") from exc

    for required in ("source_dir", "entry", "output"):
        if required not in config:
            raise BuildError(f"Missing '{required}' in {path}")
    return config


def module_id_for(path: Path, source_dir: Path) -> str:
    relative = path.relative_to(source_dir).with_suffix("")
    return ".".join(relative.parts)


def discover_modules(source_dir: Path) -> dict[str, Module]:
    if not source_dir.is_dir():
        raise BuildError(f"Source directory not found: {source_dir}")

    modules: dict[str, Module] = {}
    for path in sorted(source_dir.rglob("*.lua")):
        module_id = module_id_for(path, source_dir)
        if module_id in modules:
            raise BuildError(f"Duplicate module id: {module_id}")

        source = path.read_text(encoding="utf-8")
        dependencies = tuple(dict.fromkeys(REQUIRE_PATTERN.findall(source)))
        modules[module_id] = Module(module_id, path, source, dependencies)

    if not modules:
        raise BuildError(f"No Lua modules found under {source_dir}")
    return modules


def validate_graph(modules: dict[str, Module], entry: str) -> list[str]:
    if entry not in modules:
        raise BuildError(f"Entry module not found: {entry}")

    for module in modules.values():
        for dependency in module.dependencies:
            if dependency not in modules:
                raise BuildError(
                    f"Module '{module.module_id}' requires missing module '{dependency}'"
                )

    visiting: list[str] = []
    visited: set[str] = set()
    order: list[str] = []

    def visit(module_id: str) -> None:
        if module_id in visited:
            return
        if module_id in visiting:
            cycle_start = visiting.index(module_id)
            cycle = visiting[cycle_start:] + [module_id]
            raise BuildError("Dependency cycle: " + " -> ".join(cycle))

        visiting.append(module_id)
        for dependency in modules[module_id].dependencies:
            visit(dependency)
        visiting.pop()
        visited.add(module_id)
        order.append(module_id)

    visit(entry)
    unreachable = sorted(set(modules) - visited)
    if unreachable:
        raise BuildError(
            "Modules are not reachable from entry "
            f"'{entry}': {', '.join(unreachable)}"
        )
    return order


def lua_quote(value: str) -> str:
    return value.replace("\\", "\\\\").replace('"', '\\"')


def render_bundle(modules: dict[str, Module], order: Iterable[str]) -> str:
    ordered = list(order)
    chunks = [
        "--[[",
        "APTX LIB v2.5",
        "GENERATED FILE - DO NOT EDIT.",
        "Source: lib/ | Rebuild: python3 tools/build.py",
        "]]",
        "",
        "local __APTXModuleFactories = {}",
        "local __APTXModuleCache = {}",
        "local __APTXModuleLoaded = {}",
        "local __APTXModuleLoading = {}",
        "",
        "local function __APTXRequire(id)",
        "    if __APTXModuleLoaded[id] then",
        "        return __APTXModuleCache[id]",
        "    end",
        "",
        "    local factory = __APTXModuleFactories[id]",
        "    if not factory then",
        '        error("[APTX] Missing bundled module: " .. tostring(id))',
        "    end",
        "    if __APTXModuleLoading[id] then",
        '        error("[APTX] Circular module dependency: " .. tostring(id))',
        "    end",
        "",
        "    __APTXModuleLoading[id] = true",
        "    local result = factory()",
        "    __APTXModuleLoading[id] = nil",
        "    __APTXModuleLoaded[id] = true",
        "    __APTXModuleCache[id] = result",
        "    return result",
        "end",
        "",
    ]

    for module_id in ordered:
        module = modules[module_id]
        relative = module.path.relative_to(ROOT)
        chunks.append(f"-- module: {module_id} ({relative.as_posix()})")
        chunks.append(f'__APTXModuleFactories["{lua_quote(module_id)}"] = function()')
        chunks.append("local require = __APTXRequire")
        source = module.source.rstrip("\n")
        if source:
            chunks.append(source)
        chunks.append("end")
        chunks.append("")

    chunks.append('return __APTXRequire("app")')
    chunks.append("")
    return "\n".join(chunks)


def resolve_path(path_value: str) -> Path:
    path = Path(path_value)
    return path if path.is_absolute() else ROOT / path


def display_path(path: Path) -> str:
    try:
        return str(path.relative_to(ROOT))
    except ValueError:
        return str(path)


def build(config_path: Path) -> tuple[str, bytes, Path]:
    config = load_config(config_path)
    source_dir = resolve_path(config["source_dir"])
    output_path = resolve_path(config["output"])
    entry = config["entry"]

    modules = discover_modules(source_dir)
    order = validate_graph(modules, entry)
    rendered = render_bundle(modules, order)
    return rendered, rendered.encode("utf-8"), output_path


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--config", type=Path, default=DEFAULT_CONFIG)
    parser.add_argument("--check", action="store_true", help="fail if output is stale")
    parser.add_argument("--output", type=Path, help="override configured output path")
    args = parser.parse_args(argv)

    try:
        rendered, payload, output_path = build(args.config.resolve())
    except BuildError as exc:
        print(f"build error: {exc}", file=sys.stderr)
        return 1

    if args.output is not None:
        output_path = args.output if args.output.is_absolute() else ROOT / args.output

    if args.check:
        if not output_path.is_file():
            print(f"build check failed: output not found: {output_path}", file=sys.stderr)
            return 1
        current = output_path.read_bytes()
        if current != payload:
            print(
                f"build check failed: {output_path} is stale; run python3 tools/build.py",
                file=sys.stderr,
            )
            return 1
        print(f"build check passed: {display_path(output_path)}")
        return 0

    output_path.parent.mkdir(parents=True, exist_ok=True)
    temporary = output_path.with_name(output_path.name + ".tmp")
    temporary.write_bytes(payload)
    os.replace(temporary, output_path)
    print(
        f"built {display_path(output_path)} "
        f"({len(payload):,} bytes, {rendered.count(chr(10)):,} lines)"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
