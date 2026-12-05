# Canonical semantic model (v1)

The experimental engine accepts a versioned specification through options.spec. Legacy options.tree is wrapped in version 1. Validation produces a normalized copy rather than mutating the input. The schema allows row/column containers, slots, and one residual auto region. Tracks support px, percentages and fr. Unknown fields, duplicate slots, invalid axes, excessive tree complexity and unsupported schema versions fail explicitly.

Example:

```json
{"version":1,"root":{"kind":"row","children":[{"kind":"slot","id":"focus","size":"50%"},{"kind":"auto","size":"1fr"}]}}
```

Specification = durable intent; instance = live workspace identity, revision, windows and occupancy; geometry = derived placements and available slots. Primary and secondary runtime instances have separate identity namespaces. Window identifiers must never be serialized into the specification.

The Lua model exports normalize, serialize, workspace and instance. Serialization sorts object keys and normalizes defaults; JSON decoding, schema migration, template storage integration and full reducer semantics are subsequent slices. The current serialization implementation is limited to the restricted schema. Unsupported future versions are rejected, not guessed.

The provider validates the specification once at registration. Geometry still uses the existing pure planner. This is the first M1 slice, not a completed milestone. The existing legacy grid/preset formats remain unchanged.
