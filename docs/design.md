# Strata design rationale

Strata emerged from a keyboard-first Hyprland workflow, not from a desire to distribute a complete Linux desktop. Its interaction grammar is independent of NixOS, themes, bars, launchers and particular applications.

## Model

Primary workspaces are ordered activity contexts (study, work, leisure). Secondary workspaces are ordered, cross-context auxiliary activities (music, comms, notes, terminal, system, files). A display shows one primary and optionally one secondary above it. These are independent collections, not a two-dimensional grid of separately maintained desktops. With P primaries and S secondaries there are P*(S+1) possible scenes from P+S containers. Hyprland allows at most one visible special workspace per monitor in the reference implementation.

Switching primary context is navigation; invoking an auxiliary is a temporary interruption followed by resumption. The main-thread/background-service analogy concerns attention, not actual process scheduling. Showing and hiding a workspace does not suspend application execution. Low mechanical switching cost does not necessarily reduce cognitive interruption cost.

Window arrangement is orthogonal to workspace membership: tiled windows participate in automatic layout, floating windows have independently controlled geometry. The CSS analogy is in-flow vs out-of-flow, not CSS relative positioning itself.

## Design decisions

- Hyprland is the minimal dependency; Lua is the reference backend, legacy Hyprlang is a compatibility example.
- Nix flake and Home Manager are optional distribution mechanisms.
- Defaults must be useful, configurable, and independently removable.
- No hard-coded application launchers, hardware, theme or terminal-launch shortcut.
- Secondary names describe intended usage, not mandatory application routing.
- Auto-hide on primary changes is optional; the original homelab enabled it.
- Optional resizing and custom grids supplement dynamic tiling rather than replace it.
- Preserve the user's original homelab until an explicit migration is requested.

## Related desktop models

Traditional stacking desktops prioritize windows or apps; virtual desktops group mutually exclusive contexts. macOS Spaces and Stage Manager provide grouping, but not independently selectable named overlay workspaces. KDE Activities adds another organizational dimension; its native tiling is not equivalent to Hyprland dynamic tiling without extensions. COSMIC integrates auto-tiling and floating. Sway/i3 offer scratchpads; Omarchy is a Hyprland-based environment with a scratchpad workflow and can adopt Strata by overriding conflicting bindings. These comparisons are conceptual, not claims of measured usability or current version parity.

See [interaction model](interaction-model.md), [configuration](configuration.md), [testing](testing.md), and [layout language proposal](layout-language.md).
