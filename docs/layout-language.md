# Unified layout language — proposal, not implemented

Status: design discussion. Do not change existing CLI syntax until this contract is reviewed.

The current system has two distinct mechanisms: tile-ratio calibrates a focused Dwindle window toward a fraction of monitor width; rice replaces a workspace layout with weighted tracks or rectangular named areas. A unified command should distinguish *target*, *measurement* and *layout structure* rather than infer semantics from ambiguous numbers.

## Candidate surface syntax

| Expression | Meaning |
| --- | --- |
| 50% | Focused window width as fraction of usable workspace width |
| 800px | Focused window width in logical pixels |
| +10% | Proposed relative increase of current width (not percentage points) |
| 1 2 1 | Workspace-wide relative column weights |
| repeat(1,4) | Four equal columns |
| a b; a c | Named rectangular areas |
| reset | Restore native dynamic layout |

Consider explicit forms such as width(50%), width(800px), width(+10%), columns(1 2 1), and grid(a b; a c). Short forms could be aliases. This is not yet a selected grammar. Existing repeat uses weight then count; CSS repeat uses the opposite order. Decide whether compatibility outweighs CSS familiarity.

## Semantics to settle

- Scope: focused window, split subtree, or entire active workspace; resolve overlay before primary.
- Coordinate space: logical pixels, usable workspace area after reserved regions, outer gaps and inner gaps; distinguish monitor size from workarea.
- Absolute vs relative: desired width, weight in a track, delta relative to current size, percentage-point delta.
- Constraints: minimum client sizes, impossible targets, nested/vertical splits, floating windows, grouped windows, rounding and gap accounting.
- Window-to-area assignment: stable identity, row-major visual order, explicit named assignment; behavior when window count changes.
- Failure atomicity: parse and validate before mutation; report infeasible constraints; avoid silently leaving partial changes. Existing ratio calibration cannot guarantee rollback.
- Persistence: whether layout survives reload, window churn, workspace removal and compositor restart.
- Interface: one configurable Super+R menu with presets, custom input, preview and reset; no requirement for a particular application launcher.

## Architecture candidate

Input -> parser -> typed AST -> validation -> geometry/constraint planner -> backend capability check -> apply -> verify.

Keep the parser and planner pure and backend-independent. Separate a native split backend from explicit grid placement. A preview/dry-run should return intended geometry and feasibility without mutation. Avoid evaluating arbitrary user input as Lua; preserve the existing hex transport boundary.

## Acceptance properties

Every accepted plan has finite, nonnegative geometry; tiled areas do not overlap; rounding preserves shared edges; valid proportional layouts are scale-invariant; an infeasible plan does not silently mutate state; applying the same absolute plan twice is idempotent where backend capabilities permit it; primary and secondary workspace membership remain unchanged. Relative deltas are intentionally not idempotent.

Open question: whether exact sizing should switch to a constraint-based layout provider rather than trying to infer and calibrate the native Dwindle tree. Decide this before implementing the new language.
