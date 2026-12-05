{ config, lib, pkgs, ... }:
let
  cfg = config.programs.strata;
  inherit (lib) mkOption types mkIf;
  nullableBind = default: mkOption { type = types.nullOr types.str; inherit default; };
  p = import ../nix/packages.nix { inherit pkgs; inherit (cfg) hyprlandPackage; };
  luaString = builtins.toJSON;
  luaBind = v: if v == null then "false" else luaString v;
  luaBool = v: if v then "true" else "false";
  root = ''os.getenv("HOME") .. "/.config/hypr/strata"'';
  generated = ''
    local root = ${root}
    ${lib.optionalString (cfg.grid.enable || cfg.engine.enable) ''dofile(root .. "/layouts/rice.lua")(hl, root .. "/layouts/layout.lua", ${luaString cfg.layout})''}
    ${lib.optionalString cfg.engine.enable ''dofile(root .. "/engine/provider.lua")(hl, root .. "/engine")''}
    dofile(root .. "/core/workspaces.lua")(hl, {
      mod = ${luaString cfg.modifier},
      primary_mod = ${luaString cfg.primary.modifier},
      secondary_mod = ${luaString cfg.secondary.modifier},
      primary_count = ${toString cfg.primary.count},
      tags = { ${lib.concatMapStringsSep ", " luaString cfg.secondary.names} },
      layout = ${luaBool cfg.manageLayout},
      native_layout = ${luaString cfg.layout},
      mouse = ${luaBool cfg.mouse.enable},
      drag_bind = ${luaBind cfg.mouse.dragBinding},
      mouse_resize_bind = ${luaBind cfg.mouse.resizeBinding},
      floating_bind = ${luaBind cfg.floatingBinding},
      split_bind = ${luaBind cfg.splitBinding},
      resize = ${luaBool cfg.resize.enable},
      resize_bind = ${luaBind cfg.resize.binding},
      resize_command = ${luaString ("env TILE_RATIO_GAPS_OUT=" + toString cfg.resize.outerGap + " TILE_RATIO_PRESETS=" + lib.escapeShellArg (lib.concatStringsSep "\n" cfg.resize.presets) + " " + lib.escapeShellArg "${p.tile-ratio}/bin/tile-ratio")},
      grid = ${luaBool cfg.grid.enable},
      grid_bind = ${luaBind cfg.grid.binding},
      grid_command = ${luaString ("env STRATA_GRID_PRESETS=" + lib.escapeShellArg (lib.concatStringsSep "\n" cfg.grid.presets) + " " + lib.escapeShellArg "${p.hypr-layout-menu}/bin/hypr-layout-menu")},
    })
    ${lib.optionalString (cfg.engine.enable && cfg.engine.interactionBinding != null) ''hl.bind(${luaString cfg.engine.interactionBinding}, hl.dsp.exec_cmd(${luaString "${p.strata-overlay}/bin/strata-overlay"}))''}
    ${lib.optionalString (cfg.presets.enable && cfg.presets.binding != null) ''hl.bind(${luaString cfg.presets.binding}, hl.dsp.exec_cmd(${luaString "${p.strata-preset}/bin/strata-preset menu"}))''}
    ${lib.optionalString (cfg.layers.enable && cfg.layers.nextBinding != null) ''hl.bind(${luaString cfg.layers.nextBinding}, hl.dsp.exec_cmd(${luaString (cycle "next")}))''}
    ${lib.optionalString (cfg.layers.enable && cfg.layers.previousBinding != null) ''hl.bind(${luaString cfg.layers.previousBinding}, hl.dsp.exec_cmd(${luaString (cycle "prev")}))''}
    ${lib.optionalString (cfg.layers.enable && cfg.layers.autoHide) ''hl.on("hyprland.start", function() hl.exec_cmd(${luaString "${p.layer-autohide}/bin/layer-autohide"}) end)''}
  '';
  cycle = direction: "env STRATA_TAGS=" + lib.escapeShellArg (lib.concatStringsSep " " cfg.secondary.names) + " " + lib.escapeShellArg "${p.layer-cycle}/bin/layer-cycle" + " " + direction;
in {
  options.programs.strata = {
    enable = lib.mkEnableOption "Strata workspace management";
    hyprlandPackage = mkOption { type = types.package; default = pkgs.hyprland; description = "Hyprland package supplying hyprctl; match the running compositor."; };
    modifier = mkOption { type = types.str; default = "SUPER"; };
    primary = {
      count = mkOption { type = types.ints.between 0 9; default = 9; };
      modifier = mkOption { type = types.str; default = cfg.modifier + " + CTRL"; };
    };
    secondary = {
      names = mkOption { type = types.listOf types.str; default = [ "music" "comms" "notes" "terminal" "system" "files" ]; };
      modifier = mkOption { type = types.str; default = cfg.modifier; };
    };
    engine.enable = mkOption { type = types.bool; default = false; description = "Register experimental Strata recursive layout provider."; };
    engine.interactionBinding = nullableBind (cfg.modifier + " + SHIFT + S");
    manageLayout = mkOption { type = types.bool; default = true; };
    layout = mkOption { type = types.str; default = "dwindle"; };
    floatingBinding = nullableBind (cfg.modifier + " + V");
    splitBinding = nullableBind (cfg.modifier + " + S");
    mouse = {
      enable = mkOption { type = types.bool; default = true; };
      dragBinding = nullableBind (cfg.modifier + " + mouse:272");
      resizeBinding = nullableBind (cfg.modifier + " + mouse:273");
    };
    resize = {
      enable = mkOption { type = types.bool; default = true; };
      binding = nullableBind (cfg.modifier + " + R");
      outerGap = mkOption { type = types.ints.unsigned; default = 8; };
      presets = mkOption { type = types.listOf types.str; default = [ "1/2" "1/3" "2/3" "1/4" "3/4" "1/5" "2/5" ]; };
    };
    grid = {
      enable = mkOption { type = types.bool; default = false; };
      binding = nullableBind (cfg.modifier + " + SHIFT + R");
      presets = mkOption { type = types.listOf types.str; default = [ "1 1" "1 2 1" "repeat(1,5)" "a b; a d; c c" ]; };
    };
    presets = {
      enable = mkOption { type = types.bool; default = cfg.grid.enable || cfg.engine.enable; };
      binding = nullableBind (cfg.modifier + " + ALT + R");
    };
    layers = {
      enable = mkOption { type = types.bool; default = true; };
      autoHide = mkOption { type = types.bool; default = false; };
      nextBinding = nullableBind (cfg.modifier + " + ALT + TAB");
      previousBinding = nullableBind (cfg.modifier + " + ALT + SHIFT + TAB");
    };
  };
  config = mkIf cfg.enable {
    assertions = [
      { assertion = !cfg.presets.enable || cfg.grid.enable || cfg.engine.enable; message = "Strata presets require grid.enable or engine.enable."; }
      { assertion = builtins.length cfg.secondary.names <= 9 && lib.all (n: builtins.match "[a-zA-Z0-9_-]+" n != null) cfg.secondary.names && lib.unique cfg.secondary.names == cfg.secondary.names; message = "Strata requires at most nine unique safe secondary workspace names."; }
      { assertion = !cfg.layers.enable || cfg.secondary.names != []; message = "Disable Strata layer utilities when no secondary workspaces are configured."; }
    ];
    home.packages = lib.optionals cfg.resize.enable [ p.tile-ratio ]
      ++ lib.optionals cfg.engine.enable [ p.strata-overlay ]
      ++ lib.optionals cfg.presets.enable [ p.strata-preset ]
      ++ lib.optionals (cfg.grid.enable || cfg.engine.enable) [ p.hypr-layout ]
      ++ lib.optionals cfg.grid.enable [ p.hypr-layout-menu ]
      ++ lib.optionals cfg.layers.enable [ p.current-layer p.layer-toggle p.layer-cycle p.layer-autohide ];
    xdg.configFile = {
      "hypr/strata/core/workspaces.lua".source = ../core/workspaces.lua;
      "hypr/strata/core/workspaces.conf".source = ../core/workspaces.conf;
      "hypr/strata/layouts".source = ../layouts;
      "hypr/strata/engine".source = ../engine;
      "hypr/strata/init.lua".text = generated;
    };
  };
}
