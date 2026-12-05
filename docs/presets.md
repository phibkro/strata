# Layout templates and workspace semantics

A template is reusable layout intent, not a snapshot of running applications. A workspace assignment references a template by name; a label describes the workspace independently of layout. Both primary and secondary identities use the same schema but distinct namespaces.

Enable grid.enable in Home Manager (presets.enable follows it by default). Super+Alt+R opens the saved preset menu; customize presets.binding or set it to null. The existing Super+R ratio and Super+Shift+R grid menus remain unchanged.

Examples:

```sh
strata-preset save research '1 2 1' --label 'Research desk'
strata-preset save reading 'a b; a c' --columns '2 1'
strata-preset assign primary:2 research
strata-preset label primary:2 Study
strata-preset assign secondary:notes reading
strata-preset label secondary:notes 'Reference notes'
strata-preset apply # assigned template for current interaction workspace
strata-preset apply research
strata-preset list
strata-preset workspaces
strata-preset unassign current
```

Built-ins: balanced, focus, wide, reading. User templates persist in XDG_STATE_HOME/strata/presets.json (default ~/.local/state/strata); STRATA_STATE_DIR overrides. STRATA_PRESET_DEFAULTS can point to a JSON object of alternative default templates, including an empty object. User overrides require --replace. Labels are metadata, not compositor desktop renames. Writes use a lock and atomic replacement. Expressions are validated by the existing Lua parser. Applying requires a matching tiled-window count and the registered grid adapter.

Assignments are manually recalled, not automatically enforced on workspace entry or window churn. Automatic application requires an explicit policy for mismatched window counts, focus races, and layout restoration. Saving captures an expression supplied by the user, not inferred geometry. These are deliberate initial boundaries, pending the unified layout-language design.

## Semantic templates (experimental)

With engine.enable and the existing preset utility enabled, import a version-1 JSON specification using `strata-preset save-spec research research.json`. Assign it to primary:2 or secondary:notes as before; export with `strata-preset export-spec research`. Apply explicitly with `strata-preset apply research` or recall the current workspace assignment with `strata-preset apply`. Legacy weighted-grid presets remain supported without migration. Validation uses the same Lua model as the provider. The IPC sends bounded hex data and checks workspace identity before switching providers. The provider stores separate desired specifications by workspace key. Activation is manual, and runtime compositor acceptance and reflow when replacing an already-active specification still require VM verification. The stored template is not changed by window churn.
