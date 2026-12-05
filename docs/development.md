# Developer tools

Run nix develop for the development environment. The flake provides nix fmt (Nixfmt). Lua: StyLua, Lua language server (diagnostics/type hints). Bash: shfmt, ShellCheck (flow and quoting analysis), Bash language server. Nix: Statix, Deadnix, nil. Python: Ruff, Pyright. GitHub Actions: actionlint.

Suggested commands: stylua core layouts tests presets; shfmt -w layouts/*.sh layers/layer-* layers/current-layer; nix fmt -- .; ruff format presets tests; pyright presets tests; lua-language-server --check .; bash tests/lint.sh.

CI initially gates high-confidence ShellCheck errors, Python undefined names/syntax, Statix, Deadnix and actionlint. Full formatting and type-check gates are not yet enforced; establish a baseline before enabling them. Lua LS and Pyright provide approximate static type/dataflow analysis, not proofs of compositor behavior. Use property and VM tests for runtime semantics. No formal abstract interpreter has been implemented.

First CI run revealed malformed shell parameter expansions in both menu scripts; repaired in this change. Verify subsequent CI before claiming green.

See [merge policy](merge-policy.md) for local hooks and required GitHub branch checks.
