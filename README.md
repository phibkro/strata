# Strata

Activity-centric compositional workspace management for Hyprland.

Two independent collections of workspaces: primary workspaces for sustained activities, and secondary workspaces for globally accessible auxiliary activities. A secondary workspace overlays the current primary workspace. Each workspace maintains its own layout.

## Install

Requires an existing Hyprland session. No Nix dependency for the core. For a dependency-free Lua import pass `{ resize = false }`; the default Super+R binding expects tile-ratio on PATH.

Clone this repository into your Hyprland configuration directory (or another stable location):

```sh
git clone https://github.com/phibkro/strata ~/.config/hypr/strata
```

For Lua-mode Hyprland, add to your existing hyprland.lua:

```lua
local root = os.getenv("HOME") .. "/.config/hypr/strata"
dofile(root .. "/core/workspaces.lua")(hl, { resize = false })
```

For legacy Hyprlang, instead add to hyprland.conf:

```ini
source = ~/.config/hypr/strata/core/workspaces.conf
```

Review and remove existing conflicting bindings before reload. In particular, Super+number is often already bound by default or by Omarchy. Back up your configuration first. Remove the import to uninstall. Reload with hyprctl reload and check hyprctl configerrors.

## Nix / Home Manager

Add `strata.url = "github:phibkro/strata";` to your flake inputs and import `inputs.strata.homeManagerModules.default` into Home Manager. Set `programs.strata.enable = true;`. Then add `dofile(os.getenv("HOME") .. "/.config/hypr/strata/init.lua")` to your existing Lua configuration. The module does not overwrite it. See [configuration options](docs/configuration.md).

For packages only: `nix build github:phibkro/strata`.

## Controls

| Binding | Operation |
| --- | --- |
| Super+Ctrl+1–9 | Select primary |
| Super+Ctrl+Shift+1–9 | Move window to primary |
| Super+1–6 | Toggle secondary |
| Super+Shift+1–6 | Move window silently to secondary |
| Super+V | Toggle floating |
| Super+S | Toggle split |
| Super+R | Focused window width preset (optional tile-ratio tool) |
| Super+Shift+R | Weighted grid menu (opt-in) |
| Super+mouse drag | Move or resize |

Default secondary names (in order): music, comms, notes, terminal, system, files. Empty overlays may require moving a window there first.

Lua options: primary_count (1–9), tags (up to nine unique names), mod, primary_mod, secondary_mod, layout=false (leave existing layout), mouse=false (omit mouse bindings).

## Optional components

- [Layer utilities](layers/README.md): focus-monitor query, cycling, auto-dismiss on primary change.
- [Layout engine](layouts/README.md): original weighted grid and named-area layout engine, commands and tests.
- [Home Manager](integrations/home-manager.nix): installs the core configuration files without owning the main configuration.
- [Interaction model](docs/interaction-model.md).

Derived from [homelab/hypr-rice](https://github.com/phibkro/homelab/tree/main/src/users/nori/programs/desktop/hypr-rice). This initial extraction is not yet verified against a live compositor. Session restoration, application launchers, notification styling, and personal hardware settings are not part of the initial core. No license has been selected yet.

## Design and verification

- [Design rationale and desktop comparisons](docs/design.md)
- [Verification strategy](docs/testing.md)
- [Unified layout language proposal (not implemented)](docs/layout-language.md)

Run `bash tests/run.sh` with Lua, Bash, jq, GNU awk and Python installed, or `nix build .#checks.x86_64-linux.unit`. The real compositor test runs in a disposable VM with `nix build -L .#checks.x86_64-linux.vm`.

- [Saved templates and workspace labels](docs/presets.md)
- [Developer tools](docs/development.md)

- [Experimental compositional engine and drag transaction design](docs/compositional-engine.md)

## Development roadmap

[Strata 0.1 milestones and acceptance criteria](docs/roadmap.md) guide development. Start with stabilization; experimental layout features remain opt-in until verified.

- [Canonical semantic model](docs/semantic-model.md)
