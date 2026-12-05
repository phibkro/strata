# Strata

Activity-centric compositional workspace management for Hyprland.

Two independent collections of workspaces: primary workspaces for sustained activities, and secondary workspaces for globally accessible auxiliary activities. A secondary workspace overlays the current primary workspace. Each workspace maintains its own layout.

## Install

Requires an existing Hyprland session. No Nix dependency for the core.

Clone this repository into your Hyprland configuration directory (or another stable location):

```sh
git clone https://github.com/phibkro/strata ~/.config/hypr/strata
```

For Lua-mode Hyprland, add to your existing hyprland.lua:

```lua
local root = os.getenv("HOME") .. "/.config/hypr/strata"
dofile(root .. "/core/workspaces.lua")(hl)
```

For legacy Hyprlang, instead add to hyprland.conf:

```ini
source = ~/.config/hypr/strata/core/workspaces.conf
```

Review and remove existing conflicting bindings before reload. In particular, Super+number is often already bound by default or by Omarchy. Back up your configuration first. Remove the import to uninstall. Reload with hyprctl reload and check hyprctl configerrors.

## Controls

| Binding | Operation |
| --- | --- |
| Super+Ctrl+1–9 | Select primary |
| Super+Ctrl+Shift+1–9 | Move window to primary |
| Super+1–6 | Toggle secondary |
| Super+Shift+1–6 | Move window silently to secondary |
| Super+V | Toggle floating |
| Super+S | Toggle split |
| Super+mouse drag | Move or resize |

Default secondary names: browser, term, music, notes, comms, files. Empty overlays may require moving a window there first.

Lua options: primary_count (1–9), tags (up to nine unique names), mod, primary_mod, secondary_mod, layout=false (leave existing layout), mouse=false (omit mouse bindings).

## Optional components

- [Layer utilities](layers/README.md): focus-monitor query, cycling, auto-dismiss on primary change.
- [Layout engine](layouts/README.md): original weighted grid and named-area layout engine, commands and tests.
- [Home Manager](integrations/home-manager.nix): installs the core configuration files without owning the main configuration.
- [Interaction model](docs/interaction-model.md).

Derived from [homelab/hypr-rice](https://github.com/phibkro/homelab/tree/main/src/users/nori/programs/desktop/hypr-rice). This initial extraction is not yet verified against a live compositor. Session restoration, application launchers, notification styling, and personal hardware settings are not part of the initial core. No license has been selected yet.
