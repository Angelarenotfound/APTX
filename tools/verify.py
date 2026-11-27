#!/usr/bin/env python3
'''Verify that the modular APTX sources preserve the v2.5 public contract.'''

from __future__ import annotations

import enum
import hashlib
import json
import re
import sys
from pathlib import Path

sys.dont_write_bytecode = True
import build as bundler
from luaparser import ast

ROOT = Path(__file__).resolve().parents[1]
CONTRACT_DIR = ROOT / "tests" / "contracts"
SKIP_AST_KEYS = {
    "line",
    "start_char",
    "stop_char",
    "comments",
    "first_token",
    "last_token",
}


class VerificationError(RuntimeError):
    pass


def normalize_ast(value):
    if isinstance(value, ast.Node):
        value = value.to_json()
    if isinstance(value, enum.Enum):
        return value.value
    if isinstance(value, bytes):
        return value.decode("utf-8", "replace")
    if isinstance(value, dict):
        return {
            key: normalize_ast(item)
            for key, item in value.items()
            if key not in SKIP_AST_KEYS
        }
    if isinstance(value, list):
        return [normalize_ast(item) for item in value]
    return value


def collect_function_fingerprints(path: Path) -> dict[str, str]:
    tree = ast.parse(path.read_text(encoding="utf-8"))
    fingerprints: dict[str, str] = {}

    for statement in tree.body.body:
        if isinstance(statement, ast.LocalFunction):
            name = statement.name.id
            body = statement.body
        elif isinstance(statement, ast.Method):
            name = "APTX:" + statement.name.id
            body = statement.body
        elif isinstance(statement, ast.Function) and isinstance(statement.name, ast.Index):
            name = statement.name.idx.id + "." + statement.name.value.id
            body = statement.body
        else:
            continue

        payload = json.dumps(
            normalize_ast(body),
            sort_keys=True,
            separators=(",", ":"),
        ).encode("utf-8")
        if name in fingerprints:
            raise VerificationError(f"Duplicate top-level function '{name}' in {path}")
        fingerprints[name] = hashlib.sha256(payload).hexdigest()

    return fingerprints


def verify_syntax(source_paths: list[Path], bundle_path: Path) -> None:
    for path in source_paths:
        try:
            ast.parse(path.read_text(encoding="utf-8"))
        except Exception as exc:
            raise VerificationError(f"Syntax error in {path}: {exc}") from exc

    try:
        ast.parse(bundle_path.read_text(encoding="utf-8"))
    except Exception as exc:
        raise VerificationError(f"Syntax error in generated bundle: {exc}") from exc


def verify_function_contract(source_paths: list[Path]) -> None:
    expected = json.loads((CONTRACT_DIR / "functions.json").read_text(encoding="utf-8"))
    actual: dict[str, str] = {}
    for path in source_paths:
        for name, digest in collect_function_fingerprints(path).items():
            if name in actual:
                raise VerificationError(f"Duplicate function '{name}' across modules")
            actual[name] = digest

    missing = sorted(set(expected) - set(actual))
    extra = sorted(set(actual) - set(expected))
    changed = sorted(
        name for name in expected if name in actual and expected[name] != actual[name]
    )
    if missing or extra or changed:
        raise VerificationError(
            "Function contract changed: "
            f"missing={missing}, extra={extra}, changed={changed}"
        )
    print(f"function contract: {len(actual)} functions unchanged")


RUNTIME_MOCK = r'''
loadstring = loadstring or load
Color3 = {
    fromRGB = function(r, g, b) return {R = r, G = g, B = b} end,
    new = function(r, g, b) return {R = r, G = g, B = b} end,
}
TweenInfo = {
    new = function(duration, style, direction, repeats, reverses, delay)
        return {Time = duration or 0}
    end,
}
Enum = {
    EasingStyle = {Quad = 1, Back = 2},
    EasingDirection = {Out = 1},
}
UDim = {
    new = function() return {Offset = {X = 0, Y = 0}, Scale = {X = 0, Y = 0}} end,
}
UDim2 = {
    new = function() return {Offset = {X = 0, Y = 0}, Scale = {X = 0, Y = 0}} end,
}
local service = {}
warn = function() end
game = {
    GetService = function(_, name) return service end,
    HttpGet = function(_, url) return "" end,
}
'''

ERROR_SCENARIOS = (
    ("Section", "a:Section('Missing')"),
    ("SubSection", "a:SubSection('Missing', 'Child')"),
    ("Button", "a:Button('Missing', 'Button')"),
    ("Toggle", "a:Toggle('Missing', 'Toggle')"),
    ("Slider", "a:Slider('Missing', 'Slider', nil, 0, 10, 5)"),
    ("Menu", "a:Menu('Missing', 'Menu', 'Choose')"),
    ("Input", "a:Input('Missing', 'Input')"),
    ("Label", "a:Label('Missing', 'Label')"),
    ("Collapsible", "a:Collapsible('Missing', 'Group')"),
    ("Notify", "a:Notify(nil)"),
)


def runtime_inventory(path: Path) -> dict:
    try:
        from lupa import LuaRuntime
    except ImportError as exc:
        raise VerificationError(
            "Lupa is required for runtime verification; run "
            "python3 -m pip install -r tools/requirements.txt"
        ) from exc

    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.execute(RUNTIME_MOCK)
    runner = lua.eval(
        "function(src) "
        "local chunk, err = loadstring(src); "
        "if not chunk then error(err) end; "
        "return chunk() "
        "end"
    )
    result = runner(path.read_text(encoding="utf-8"))
    if result is None:
        raise VerificationError(f"Runtime did not return APTX from {path}")

    lua_type = lua.eval("type")
    config = result["Config"]
    getmetatable = lua.eval("getmetatable")
    metatable = getmetatable(config)
    callable_type = lua_type(metatable.__call) if metatable is not None else "nil"

    return {
        "aptx_types": {
            str(key): lua_type(value) for key, value in result.items()
        },
        "config_keys": sorted(str(key) for key in config.keys()),
        "config_callable": callable_type == "function",
        "theme_keys": sorted(str(key) for key in result["Theme"].keys()),
    }


def verify_runtime_contract(bundle_path: Path) -> None:
    expected = json.loads((CONTRACT_DIR / "api.json").read_text(encoding="utf-8"))
    actual = runtime_inventory(bundle_path)

    if actual["aptx_types"] != expected["aptx_types"]:
        expected_keys = set(expected["aptx_types"])
        actual_keys = set(actual["aptx_types"])
        raise VerificationError(
            "APTX API changed: "
            f"missing={sorted(expected_keys - actual_keys)}, "
            f"extra={sorted(actual_keys - expected_keys)}, "
            f"types={actual['aptx_types']}"
        )
    if actual["config_keys"] != expected["config_keys"]:
        raise VerificationError(
            f"APTX.Config API changed: {actual['config_keys']} != {expected['config_keys']}"
        )
    if actual["config_callable"] != expected["config_callable"]:
        raise VerificationError("APTX.Config callability changed")
    if actual["theme_keys"] != expected["theme_keys"]:
        raise VerificationError("Theme public keys changed")
    print(
        f"runtime contract: {len(actual['aptx_types'])} APTX keys, "
        f"{len(actual['config_keys'])} Config methods"
    )


def normalize_error_position(message: str) -> str:
    return re.sub(r'\[string "[^"]+"\]:\d+:', "[source]:", message)


def error_inventory(path: Path) -> list[dict]:
    try:
        from lupa import LuaRuntime
    except ImportError as exc:
        raise VerificationError(
            "Lupa is required for runtime verification; run "
            "python3 -m pip install -r tools/requirements.txt"
        ) from exc

    lua = LuaRuntime(unpack_returned_tuples=True)
    lua.execute(RUNTIME_MOCK)
    runner = lua.eval("function(src) return loadstring(src)() end")
    aptx = runner(path.read_text(encoding="utf-8"))
    lua_type = lua.eval("type")

    actual = []
    for name, expression in ERROR_SCENARIOS:
        value = lua.eval("function(a) return " + expression + " end")(aptx)
        actual.append({"name": name, "result_type": lua_type(value)})

    errors = aptx["GetErrors"]()
    error_count = lua.eval("function(items) return #items end")(errors)
    if error_count != len(actual):
        raise VerificationError(
            f"Expected {len(actual)} constructor errors, got {error_count}"
        )

    for index, row in enumerate(actual, 1):
        error = errors[index]
        row["context"] = str(error["ctx"])
        row["message"] = normalize_error_position(str(error["err"]).splitlines()[0])
    return actual


def verify_error_contract(bundle_path: Path) -> None:
    expected = json.loads((CONTRACT_DIR / "errors.json").read_text(encoding="utf-8"))
    actual = error_inventory(bundle_path)
    if actual != expected:
        raise VerificationError(f"Constructor error contract changed: {actual}")
    print(f"error contract: {len(actual)} constructor failure modes unchanged")


def verify_consumers(expected_api: dict) -> None:
    allowed = set(expected_api["aptx_types"])
    unknown: dict[str, set[str]] = {}
    method_pattern = re.compile(r"\bAPTX\s*:\s*([A-Za-z_][A-Za-z0-9_]*)")
    field_pattern = re.compile(r"\bAPTX\s*\.\s*([A-Za-z_][A-Za-z0-9_]*)")

    for path in sorted((ROOT / "scripts").glob("*.lua")):
        text = path.read_text(encoding="utf-8")
        names = set(method_pattern.findall(text)) | set(field_pattern.findall(text))
        missing = sorted(names - allowed)
        if missing:
            unknown[path.name] = set(missing)

    if unknown:
        raise VerificationError(f"Consumer scripts use unknown APTX API: {unknown}")
    print("consumer contract: all APTX references are exported")


def verify_fresh_bundle(rendered: str, output_path: Path) -> None:
    expected = rendered.encode("utf-8")
    if not output_path.is_file():
        raise VerificationError(f"Generated output not found: {output_path}")
    current = output_path.read_bytes()
    if current != expected:
        raise VerificationError(
            f"Generated output is stale: {output_path}; run python3 tools/build.py"
        )
    print(f"generated output: fresh ({len(expected):,} bytes)")


def main() -> int:
    try:
        config_path = ROOT / "tools" / "build.json"
        rendered, payload, output_path = bundler.build(config_path)
        rendered_again, payload_again, _ = bundler.build(config_path)
        if payload != payload_again:
            raise VerificationError("Build is not deterministic")

        source_paths = sorted((ROOT / "lib").rglob("*.lua"))
        verify_syntax(source_paths, output_path)
        print(f"syntax: {len(source_paths)} modules + generated bundle OK")

        verify_function_contract(source_paths)
        verify_runtime_contract(output_path)
        verify_error_contract(output_path)
        expected_api = json.loads((CONTRACT_DIR / "api.json").read_text(encoding="utf-8"))
        verify_consumers(expected_api)
        verify_fresh_bundle(rendered, output_path)
        print("verification: PASSED")
        return 0
    except (VerificationError, bundler.BuildError) as exc:
        print(f"verification failed: {exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
