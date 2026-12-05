# Verification strategy

Strata separates pure layout computation, configuration, shell transport and real compositor behavior. Tests are deliberately layered.

| Level | What it verifies | Command |
| --- | --- | --- |
| Unit | Parser, geometry, adapter state and error handling | bash tests/run.sh |
| Property | Coverage, non-overlap, bounds, scale invariance, repeat equivalence, arity | lua tests/properties.lua layouts/layout.lua |
| Fuzz | 20,000 byte-level mutations of seed inputs, bounded parser behavior | lua tests/fuzz.lua layouts/layout.lua |
| Mutation | Six selected semantic defects must be detected | python3 tests/mutation.py |
| Integration | Mocked compositor API bindings and shell IPC transport | bash tests/run.sh |
| Nix | Package build and real Home Manager evaluation | nix flake check --no-build |
| VM | Real Hyprland, Wayland clients, workspace isolation, toggle, float and layout reset | nix build -L .#checks.x86_64-linux.vm |

Set STRATA_SEED for reproducible randomized tests. CI uses additional fixed seeds. The mutation score measures only the explicitly listed mutants, not arbitrary fault coverage. Fuzzing is deterministic input mutation, not coverage-guided fuzzing.

The VM uses a real logind seat, virtio GPU and software rendering, not the host compositor. It is based on the original homelab VM test approach. It drives real IPC dispatches and checks live compositor state. Physical key injection, multiple monitors, auto-hide races, focus restoration, exact ratio convergence and session persistence are not fully tested by this initial suite. Add those as separate journeys rather than silently treating mock tests as proof.

The workflow is intended to run on push and pull requests. A missing KVM device fails the VM job rather than silently skipping it. Inspect job logs and the VM result before claiming support. A flake lock should be generated and committed after the first successful evaluation to pin dependencies.
