# Strata 0.1 roadmap

Goal: a usable, verified Hyprland desktop with dynamic tiling that can be progressively constrained, visually edited and saved as reusable semantic workspace layouts. This is the canonical development plan; update evidence and acceptance criteria after each milestone. Do not treat committed code as verified until tests pass.

## M0 — Stabilize

- [x] Portable core, Home Manager module and flake package.
- [x] Fast tests, Nix builds, static-analysis gate and isolated real-compositor VM.
- [x] All four CI jobs green on the same revision (ccba5f4, run 47520075155).
- [x] Commit flake.lock and verify pinned Nix build (run 47520330632).
- [ ] Optional owner follow-up: require PRs and lint/fast/nix/vm checks on main. Explicitly not a development blocker.
- [x] Validate experimental provider on real Hyprland, including primary and secondary workspaces (run 47521577570).

Evidence: [run 47520075155](https://github.com/phibkro/strata/actions/runs/47520075155) passed all four jobs on ccba5f4. The lock is reconstructed from the successful Nix input-resolution logs and Git commit timestamps; validate it in the next CI run with lock updates disabled. Experimental provider VM coverage now checks registration, reserved-slot geometry and primary/secondary membership isolation; assignment and drag gestures still require additional tests.

Latest evidence: runs 47520330632 and 47520458581 passed fast, lint and Nix but timed out waiting for lua:strata activation on workspace 1, before geometry assertions. The next test uses a fresh workspace to isolate possible interaction with prior rice rules; this is a hypothesis, not a verified root cause.

## M1 — Canonical semantic model

Separate versioned, serializable layout specification (containers, units, constraints, slots, allocation policies), runtime instance (workspace identity, live windows, occupancy, floating state, revision) and disposable computed geometry (rectangles, drop targets, diagnostics). Validate at boundaries. No arbitrary code evaluation in user-facing DSL.

Acceptance: round-trip templates without live window identifiers; reject invalid trees, duplicate slots and unsupported units; independently retain primary and secondary layouts. Add schema migration and deterministic serialization tests.

Initial M1 slice: versioned normalized layout model, deterministic serialization, namespace-separated instances, provider integration and regression tests. JSON decoding, migration and persistent template round-trip remain pending. See [semantic model](semantic-model.md).

## M2 — Compositional algebra

Start with recursive row/column, semantic slots, residual auto allocation, px/%/fr, gaps, min/max and bounded flex growth/shrink. Integrate named grid areas into the same tree; defer full CSS compatibility, stack/tab semantics and arbitrary cross-tree relational constraints until useful. Keep native Dwindle as default and experimental provider opt-in.

Acceptance: coverage where intended, non-overlap, stable order, deterministic geometry, empty reserved slots, explicit infeasibility, automatic regions adapt to window churn; property and mutation tests.

## M3 — Reactive runtime

Use a reducer: state + event -> state -> pure plan -> backend application -> observation. Handle window open/close/move/float, workspace activation, monitor geometry change and constraint edits. Maintain revisions; stale previews cannot commit. Preserve desired layout during infeasibility and explicitly report fallback. Test generated event sequences against invariants, including independence of workspace membership and layout participation.

Acceptance: state-machine tests and VM journeys with actual window churn; no silent window loss or accidental cross-workspace moves.

## M4 — Visual interaction

Separate live window manipulation from template editing; both update the same model. Implement a verified pointer/preview adapter, potentially a layer-shell surface, rather than relying on undocumented hooks. Begin captures revision and identity; hover hit-tests slots; mode changes recompute the same pure plan used by commit; drop validates revision; Escape cancels. Outline slots, highlight target, show projected rectangles and displaced occupants. Replace displaces occupants to residual auto; share retains occupants in local layout. Add divider edits, undo/redo, then split/merge and swap if useful.

Acceptance: real input and visible preview in VM; cancel leaves state unchanged; preview and committed plan agree; stale or infeasible drop rejected; undo restores valid previous specification. Test pointer capture, modifiers, monitor boundaries and focus restoration.

## M5 — Persistence and workspace profiles

Save versioned layout intent rather than transient geometry or process identifiers. Profile separates identity, label, icon, template reference and activation policy. Manual default; on-enter/reactive opt-in. Provide save/recall/assign/edit, clear diagnostics on mismatched windows, and unified configurable Super+R interface. Existing CLI remains compatible until documented migration.

Acceptance: restart/reload retains templates and profile assignments; both primary and secondary support independent templates; atomic persistence, corruption and concurrent write tests.

## M6 — Release

Document installation, opt-outs, keybinding conflicts, known limitations and tested Hyprland version. Verify standalone and Home Manager installs; provide Omarchy integration as appropriate. Release only on green required checks. No automatic migration of homelab until explicitly requested.

## Working method

Work in small vertical slices, each including design, implementation, tests, docs and CI evidence. Prioritize the earliest unmet acceptance criterion. Keep experimental features opt-in. Add regression tests for defects. Review proposed semantic changes before breaking existing behavior. No promise of full CSS or arbitrary constraint solver in 0.1.

See [design](design.md), [layout language](layout-language.md), [engine](compositional-engine.md), [testing](testing.md), and [merge policy](merge-policy.md).

### Subsequent implementation evidence

M1: restricted JSON decode/encode round-trip, provider file loading and schema boundary tests added. M3: pure reconciliation reducer and revision invalidation for workarea changes; randomized event sequence tests added. Neither milestone is complete until CI and persistence/interaction acceptance criteria pass. Server settings remain optional owner follow-up.

M1/M5 increment: named semantic JSON import/export, shared legacy preset storage, independent workspace assignments and manual apply IPC added. Regression tests exercise restart-style CLI round-trips and invalid replacement preservation. Runtime activation remains experimental; no GitHub settings changed.

M2 increment: hard main-axis min/max constraints, bounded fractional distribution and saturation redistribution implemented with 3,000 randomized cases. Fresh-workspace VM activation still timed out in run 47520765531; rule interference was not sufficient to explain the failure. Do not mark the experimental provider verified.

M0 diagnostic increment: select the experimental provider through startup workspace rules for primary 3 and secondary music, then independently verify runtime activation through the real template IPC on primary 4. VM failures now dump workspaces, layout registry, config errors and rolling log in addition to client geometry. Prior activation assertions remain; the runtime rule test now exercises the production IPC. No root cause claimed until CI completes.

M0: diagnostic run 47521258270 reported lua:rice for both workspaces configured with lua:strata, despite distinct registration names. Adopt a single registered provider with explicit per-workspace semantic dispatch as a compatibility strategy. VM tests verify semantic geometry, not just the provider label. This is a workaround for observed behavior, not proof of the upstream cause. Runtime tests pending.

M0 verified: run 47521577570 passed all four gates for the unified provider. M4 increment: pure begin/hover/preview/drop/undo sessions, recomputed commit tokens, one-step workspace-local undo, and immediate geometry application through layout messages. Real input and rendered previews remain pending. The new revision must pass CI before claiming verification.

M4: run 47521851480 passed all four gates for interaction session core. External begin/preview/cancel IPC and token-based drop command added, with non-mutating preview VM regression. Actual drop dispatch and desktop renderer remain to verify.

M4: run 47522100184 passed lint, fast and Nix but failed preview IPC JSON decoding. Explicit target selection and raw-response diagnostics added. A temporary Tk preview frontend is packaged; no layer-shell rendering or real drop yet. Do not claim desktop interaction verified.

M4: run 47522913536 showed begin IPC returned literal ok rather than JSON; lint, fast and Nix passed. Implement explicit per-request runtime-directory replies and exercise the production client in VM. Await CI before claiming the transport fixed.

M4: explicit response transport verified by all four CI jobs in run 47523165643. Drop now uses documented layout dispatch plus callback acknowledgement, with real VM assertions for projected/committed plan equality, replace, share and undo. Tk selector requests drop on click. Native layer-shell and input tests still pending.

M4 increment: native Wayland overlay using GTK3 layer-shell, shared Python RPC client and configurable modal binding added. Geometry is output-local with no exclusive workarea reservation. Native hold-drag initiation and automated input tests pending. Previous drop VM still running when committed.

M4: runs 47524121324 and 47524307020 passed all four jobs, verifying actual replace/share/undo and the native overlay package. Add real layer mapping, screenshot, Escape input and unchanged-client-geometry assertions. Modal selector now requires a press originating on its surface before release can commit; native hold-drag initiation remains separate. New CI pending.

M4: native overlay test in run 47524588814 failed at GTK import because Pango typelib was absent from the runtime search path. Include both dev and out package outputs for introspection dependencies, and add a direct import check before mapping the overlay. Existing compositor placement checks reached the overlay test successfully. Await runtime CI.

Stability: run 47524933273 Nix unit build exposed a broken pipe in tile-ratio menu input. Replace producer pipeline with a here-string, preserving menu exit status, and select first matching jq result without head. Native overlay VM was still running at inspection. Retest all gates.

M4: extend native overlay VM journey to seed a slot occupant, select a second window, send Tab and a real left click, verify shared geometry and unchanged membership. Pointer enter now updates the preview. This adds modal input coverage, not native compositor hold-drag interception. CI pending.

M4: run 47525152229 passed fast, lint and Nix but VM driver type checking rejected nonexistent send_mouse_click. Use the QEMU monitor mouse_button press/release commands through send_monitor_command instead, preserving the real-input test and its geometry assertions. Runtime verification pending. Prior baseline 47525064912 passed all four jobs.

M4: run 47525535980 passed lint, fast and Nix; VM reached the pointer journey but rejected the legacy movecursor dispatcher. Use the documented Lua hl.dsp.cursor.move dispatcher and explicitly check cursor coordinates before input. QEMU mouse commands remain in place; actual pointer commit still needs runtime verification.

M4: run 47525745397 passed all four jobs, including native pointer placement and Tab share mode. Added pure adjacent-track divider discovery and constraint-edit previews, with deterministic tests for geometry, min bounds and scaling. Divider edits intentionally convert the affected sibling group to percentages; existing min/max remain authoritative. No compositor commit or GUI divider gesture yet. Native hold-drag initiation remains pending.

M4: divider transactions through acknowledged compositor dispatch; resize preview/commit RPC, revision checks, unified spec+occupancy undo history. Real VM tests compare preview and commit, check actual window widths and restore previous constraint geometry. GUI divider handles and persistence pending; CI pending.
