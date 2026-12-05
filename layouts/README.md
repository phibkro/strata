# Optional layout engine

Original Lua grid parser and Hyprland layout adapter extracted from homelab, plus CLI/menu, tile-ratio utilities and unit tests. This is a separate feature from the workspace model.

For Lua mode load the adapter in your configuration after defining root:

```lua
dofile(root .. "/layouts/rice.lua")(hl, root .. "/layouts/layout.lua", "dwindle")
```

The adapter registers lua:rice and its existing hypr_rice_apply_hex bridge. Install hypr-layout.sh as hypr-layout on PATH before using the menu. The shell tools retain their upstream names and conventions. Menu requires fuzzel, tile-ratio requires jq and supporting standard utilities. Review script dependencies and options before use. Tests were copied but have not been executed in the new repository.

The original live compositor test and spacer-specific integration are not included yet.
