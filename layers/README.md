# Optional layer utilities

Lua-mode Hyprland only. Requires Bash, jq, socat and hyprctl. Put the scripts on PATH (or invoke with bash and an absolute path). Set STRATA_TAGS to a space-separated list matching your core tags if customized. Optional notifications require notify-send.

- current-layer: focused monitor's visible secondary name.
- layer-toggle NAME: toggle a named secondary, optionally announce on show.
- layer-cycle next|prev: cycle through secondary workspaces.
- layer-autohide: subscribe to workspace events and dismiss the focused monitor's visible secondary on primary change.

Run one instance of layer-autohide per compositor session, e.g. via your session manager. This is not a focus-change listener; it reacts to regular workspace changes. Add optional cycle bindings to your existing Lua configuration:

```lua
hl.bind("SUPER + ALT + TAB", hl.dsp.exec_cmd("layer-cycle next"))
hl.bind("SUPER + ALT + SHIFT + TAB", hl.dsp.exec_cmd("layer-cycle prev"))
```

To enable notification-aware direct toggles, replace the core's direct toggle binding with an exec_cmd call to layer-toggle.

IPC event ordering, empty-workspace behavior and multiple monitors have not been live-tested in this extraction.
