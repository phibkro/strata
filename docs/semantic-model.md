# Canonical semantic model (v1)

The experimental engine accepts a versioned specification through options.spec. Legacy options.tree is wrapped in version 1. Validation produces a normalized copy rather than mutating the input. The schema allows row/column containers, slots, and one residual auto region. Tracks support px, percentages and fr. Unknown fields, duplicate slots, invalid axes, excessive tree complexity and unsupported schema versions fail explicitly.

Example:

```json
{"version":1,"root":{"kind":"row","children":[{"kind":"slot","id":"focus","size":"50%"},{"kind":"auto","size":"1fr"}]}}
```

Specification = durable intent; instance = live workspace identity, revision, windows and occupancy; geometry = derived placements and available slots. Primary and secondary runtime instances have separate identity namespaces. Window identifiers must never be serialized into the specification.

The Lua model exports normalize, serialize, workspace and instance. Serialization sorts object keys and normalizes defaults; JSON decoding, schema migration, template storage integration and full reducer semantics are subsequent slices. The current serialization implementation is limited to the restricted schema. Unsupported future versions are rejected, not guessed.

The provider validates the specification once at registration. Geometry still uses the existing pure planner. This is the first M1 slice, not a completed milestone. The existing legacy grid/preset formats remain unchanged.

## Lifecycle and reactive transitions

The bounded decoder in engine/json.lua accepts the restricted canonical JSON subset (objects, arrays, numbers and unescaped schema strings). It deliberately rejects arbitrary JSON escapes, boolean/null values and duplicate keys. Use model.normalize(json.decode(bytes)) to validate loaded intent; unknown versions are rejected. The provider accepts options.spec_path to load a saved JSON file at registration. This enables round-tripping source files without evaluating Lua. Named-template CLI and per-workspace specification selection are still pending.

engine/reducer.lua reconciles window membership and monitor workarea into a fresh runtime state. Geometry changes and membership changes invalidate previews via revision increments. Removed windows are pruned from occupancy, never from saved intent. Drop previews additionally carry workspace identity. The provider uses the reducer for target reconciliation and clear. Tests exercise 1,500 randomized state sequences. Full lifecycle events and compositor-side interactive previews remain pending.

## Bounded track sizing

Nodes accept optional min and max along their parent's main axis, in logical pixels (number or px) or percentages of the available track extent after gaps. These are hard bounds. A fixed size outside its bounds is infeasible; fractional tracks start at their minima, then distribute free space proportionally and redistribute when a maximum is reached. If every track saturates, leftover space stays unused. This deliberately small algebra is not full CSS Flexbox or Grid track sizing. Root bounds are not applied because the root receives the workarea. Cross-axis constraints, flex-basis/shrink and priority relaxation remain future work.
