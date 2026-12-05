# Verification and merge policy

Install the staged-tree Git hook with `bash scripts/install-hooks.sh`. It runs the same static-analysis script as the CI lint check, against the index contents. Alternatively use the supplied pre-commit configuration with `nix develop --command pre-commit install` (working-tree pre-commit framework semantics); use one hook mechanism, not both.

Local hooks are opt-in per clone and can be bypassed. Server-side enforcement is therefore necessary.

In GitHub Settings → Rules → Rulesets, create an active branch ruleset targeting main. Require pull requests, require the status checks named lint, fast, nix and vm once they have appeared on a PR, require branches to be up to date, and restrict bypass to explicitly authorized administrators (or none). The lint check runs tests/lint.sh and rejects static-analysis failures. Do not merge red or missing checks. Repository administration is not available through the current GitHub integration, so these settings need an owner to enable them. Workflow execution alone does not enforce merges.

The hook requires Nix and the development shell. The source tree should carry a committed flake.lock for reproducible versions. 
