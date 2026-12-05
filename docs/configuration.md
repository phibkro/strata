# Configuration

Home Manager example:

```nix
{
  imports = [ inputs.strata.homeManagerModules.default ];
  programs.strata = {
    enable = true;
    primary.count = 9;
    secondary.names = [ "music" "comms" "notes" "terminal" "system" "files" ];
    resize = {
      enable = true;
      binding = "SUPER + R";
      outerGap = 8;
      presets = [ "1/2" "1/3" "2/3" "1/4" "3/4" ];
    };
    grid.enable = true;
    layers.autoHide = false;
  };
}
```

Import generated init.lua from your existing Hyprland Lua config. All features have defaults; disable optional features via their enable flag, set individual bindings to null, set primary.count = 0 to omit primary bindings, and set secondary.names = [] with layers.enable = false to omit overlays. Change modifier, primary.modifier, secondary.modifier, layout, manageLayout, floatingBinding, splitBinding, mouse.enable/dragBinding/resizeBinding, resize.binding/presets/outerGap, grid.binding/presets, layers.nextBinding/previousBinding/autoHide, and hyprlandPackage as needed.

The resize menu targets an absolute fraction of monitor width using Dwindle split-ratio adjustments. This is not a guaranteed exact solver: nested or vertical splits and gaps may prevent convergence, and failed calibration can leave geometry changed. Relative grid weights and named areas are available through the optional grid engine (Super+Shift+R). Neither feature is required for ordinary tiling.

For manual Lua use, options are primary_count, tags, mod, primary_mod, secondary_mod, layout, native_layout, mouse, floating_bind, split_bind, drag_bind, mouse_resize_bind, resize, resize_bind, resize_command, grid, grid_bind, grid_command. Boolean false disables individual bindings; resize defaults on and grid defaults off. Set resize=false if tile-ratio is not installed. Legacy Hyprlang is a static core example; resize and grid are Lua-mode utilities.

No terminal-launch binding is included. The terminal overlay is simply a workspace name.
