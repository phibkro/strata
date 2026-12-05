{ pkgs, hyprlandPackage ? pkgs.hyprland }:
let
  inherit (pkgs) lib;
  script = name: file: deps: pkgs.writeShellScriptBin name ''
    export PATH=${lib.makeBinPath deps}:$PATH
    ${builtins.readFile file}
  '';
  current-layer = script "current-layer" ../layers/current-layer [ hyprlandPackage pkgs.jq ];
  layer-toggle = script "layer-toggle" ../layers/layer-toggle [ current-layer hyprlandPackage ];
  layer-cycle = script "layer-cycle" ../layers/layer-cycle [ current-layer hyprlandPackage ];
  layer-autohide = script "layer-autohide" ../layers/layer-autohide [ current-layer hyprlandPackage pkgs.socat ];
  tile-ratio = script "tile-ratio" ../layouts/tile-ratio.sh [ hyprlandPackage pkgs.fuzzel pkgs.jq pkgs.gawk pkgs.coreutils ];
  hypr-layout = script "hypr-layout" ../layouts/hypr-layout.sh [ hyprlandPackage pkgs.coreutils ];
  hypr-layout-menu = script "hypr-layout-menu" ../layouts/hypr-layout-menu.sh [ hypr-layout pkgs.fuzzel ];
  strata-preset = pkgs.writeShellScriptBin "strata-preset" ''
    export PATH=${lib.makeBinPath [ pkgs.python3 pkgs.lua pkgs.fuzzel hyprlandPackage hypr-layout ]}:$PATH
    export STRATA_LAYOUT_VALIDATOR=${../presets/validate.lua}
    export STRATA_LAYOUT_CORE=${../layouts/layout.lua}
    export STRATA_ENGINE_ROOT=${../engine}
    exec python3 ${../presets/strata-preset.py} "$@"
  '';
  strata-interact = pkgs.writeShellScriptBin "strata-interact" ''
    export PATH=${lib.makeBinPath [ (pkgs.python3.withPackages (ps: [ ps.tkinter ])) hyprlandPackage ]}:$PATH
    exec python3 ${../presets}/strata-interact.py "$@"
  '';
  strata-overlay = pkgs.writeShellScriptBin "strata-overlay" ''
    export PATH=${lib.makeBinPath [ (pkgs.python3.withPackages (ps: [ ps.pygobject3 ps.pycairo ])) hyprlandPackage ]}:$PATH
    export GI_TYPELIB_PATH=${lib.makeSearchPathOutput "dev" "lib/girepository-1.0" [ pkgs.gtk3 pkgs.gtk-layer-shell pkgs.glib pkgs.gobject-introspection pkgs.pango pkgs.gdk-pixbuf pkgs.atk pkgs.harfbuzz ]}:${lib.makeSearchPathOutput "out" "lib/girepository-1.0" [ pkgs.gtk3 pkgs.gtk-layer-shell pkgs.glib pkgs.gobject-introspection pkgs.pango pkgs.gdk-pixbuf pkgs.atk pkgs.harfbuzz ]}:${"$"}{GI_TYPELIB_PATH:-}
    export LD_LIBRARY_PATH=${lib.makeLibraryPath [ pkgs.gtk3 pkgs.gtk-layer-shell ]}:${"$"}{LD_LIBRARY_PATH:-}
    export GDK_BACKEND=wayland
    exec python3 ${../presets}/strata-overlay.py "$@"
  '';
  strata = pkgs.symlinkJoin {
    name = "strata";
    paths = [ current-layer layer-toggle layer-cycle layer-autohide tile-ratio hypr-layout hypr-layout-menu strata-preset strata-interact strata-overlay ];
    postBuild = ''
      mkdir -p "$out/share/strata"
      cp -r ${../core} "$out/share/strata/core"
      cp -r ${../layouts} "$out/share/strata/layouts"
      cp -r ${../engine} "$out/share/strata/engine"
    '';
  };
in { inherit strata current-layer layer-toggle layer-cycle layer-autohide tile-ratio hypr-layout hypr-layout-menu strata-preset strata-interact strata-overlay; }
