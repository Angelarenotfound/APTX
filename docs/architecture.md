# APTX library architecture

`main.lua` is the generated, single-file library consumed by the game scripts. The
editable source lives in `lib/`; `tools/build.py` embeds those modules into one
Luau chunk with a small internal module loader.

## Layout

```text
lib/
├── app.lua                 # entry point, Setup and public exports
├── core/                   # state, services, resources, theme, config and utilities
├── ui/                     # window chrome, primitives, search, notifications and frames
└── components/             # sections and reusable widgets

tools/
├── build.py                # deterministic bundle generator
├── verify.py               # syntax, contract and consumer checks
├── build.json              # source/entry/output configuration
└── requirements.txt        # Python verification dependencies

tests/
├── contracts/              # immutable v2.5 API/function/error baselines
└── runtime_smoke.py        # optional mocked Roblox runtime comparison
```

## Module rules

1. There is exactly one `APTX` table, owned by `core/state.lua`.
2. Public methods are registered on that shared table. Feature modules do not
   create copies of `APTX`, `Theme`, `Icons`, `ConfigMod` or `APTXConfig`.
3. Dependencies point toward `core/`. UI and component modules may depend on
   other UI modules, but the dependency graph must remain acyclic.
4. Cross-module calls that existed in the original file remain calls on the
   shared `APTX` table where practical, preserving method behavior.
5. Only `core/resources.lua` performs remote requests.
6. Source modules use `require("module.id")`; the builder resolves these calls
   internally. The generated file never depends on a filesystem `require`.
7. The generated `main.lua` must not be edited manually.

## Build

```bash
python3 tools/build.py          # regenerate main.lua
python3 tools/build.py --check  # fail if main.lua is stale
python3 tools/verify.py         # full contract verification
```

Install the optional verification dependencies with:

```bash
python3 -m pip install -r tools/requirements.txt
```

## Adding a component

1. Create `lib/components/<name>.lua`.
2. Import only the shared state and helpers that the component needs.
3. Define the public method on the shared `APTX` table without changing the
   established component contract.
4. Require the new module from `lib/app.lua`.
5. Run `python3 tools/build.py` and `python3 tools/verify.py`.

## Compatibility contract

The verifier checks:

- Luau syntax for every module and the generated bundle.
- Normalized AST fingerprints for all original top-level functions.
- The exported `APTX`, `APTX.Config` and `Theme` API inventory.
- Constructor error contexts and failure modes.
- All `APTX` references used by the game scripts.
- Deterministic generation and a fresh `main.lua`.

Error contexts such as `Section:<name>` are preserved. Source line numbers in
runtime error text naturally refer to the generated bundle rather than the old
single-file source.
