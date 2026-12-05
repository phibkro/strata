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

## Proposed decision record (review before implementation)

1. **One typed language, two kinds of operation.** Persistent declarative workspace layout plans and one-shot focused-window adjustments are different types. A relative delta is never stored as a persistent template. Use explicit canonical forms, with shorthand only at the UI boundary.
2. **Reference frame.** All geometry uses compositor logical coordinates. Percentages refer to usable workarea (reserved regions and outer gaps removed). Track gaps are subtracted exactly once before distributing remaining space. Width constraints refer to the outer tile rectangle, not client content.
3. **Grammar candidate.** `width(50%)`, `width(800px)`, `width(+10%)`, `columns(1fr 2fr 1fr)`, `rows(1fr 2fr)`, `grid(a b; a c)`, `reset`. In canonical track syntax use `repeat(4, 1fr)` (CSS count-first); retain existing legacy parser unchanged until an explicit compatibility migration. `+10%` is a multiplier on current width, not percentage points. Mixed fixed and fractional tracks are a proposed later extension.
4. **Solver/backend separation.** Keep Dwindle as normal automatic layout. Use a dedicated layout provider for explicit deterministic plans; do not promise exact geometry from probing Dwindle. If a focused resize cannot be safely represented, return unsupported or infeasible rather than silently changing layout topology. A future native resize adapter may be best-effort and must report residual error.
5. **Assignment.** Bind areas to window stable identities at activation; visual row-major ordering is the initial default. Floating windows are excluded. Preserve existing assignments while windows survive. Explicit named application roles are a future feature, not assumed.
6. **Arity and churn.** Initial policy is strict: if a template expects N windows and N are not present, do not apply it. If an already applied template loses/gains windows, use an explicit native fallback while preserving the desired template, then reapply only when matching and configured. No automatic floating or closing of windows. Persistent empty slots or adaptive overflow are future policies.
7. **Workspace profiles.** Separate identity, label, icon, desired template and application policy. Profiles can be declarative or mutable; declarative defaults plus explicit user overrides are preferred. Persist intent, not process IDs or actual geometry. Labels must be readable by bars/launchers without affecting workspace identity.
8. **Activation policy.** Manual recall is the default. Optional on-enter and on-churn policies must be explicitly enabled per workspace. Resolve workspace identity when a command is invoked, verify again before apply; never accidentally apply a delayed menu choice to another context.
9. **Transactions.** Parse -> validate -> snapshot -> plan -> capability check -> apply -> verify. Reject invalid plans before side effects. Use revision tokens to detect focus/topology changes. Restore the previous provider/plan on verification failure when possible; report partial failure and residual geometry if rollback cannot be guaranteed.
10. **Unified menu.** Super+R opens resize, layout presets, custom expression, preview, save/assign and reset actions. Existing shortcuts stay compatible until migration. The menu is an adapter; CLI and programmatic APIs use the same parser/planner.

### Open decisions

- Should fixed-size constraints be hard requirements or preferences? Proposed: hard by default; explicitly marked soft preferences may relax with a visible report.
- Should missing windows retain empty space? Proposed: strict default, optional reserved slots later.
- Should default workspace profiles specify layouts? Proposed: no, preserve Dwindle and let users opt in.
- Should templates support arbitrary nesting or only rectangular grids? Proposed: rectangular grids first, add recursive split trees only if real use cases require them.

These are proposed contracts, not implemented behavior. Review them before replacing the existing resize and grid commands.
