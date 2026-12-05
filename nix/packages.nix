{ pkgs, hyprlandPackage ? pkgs.hyprland }:
let
  lib = pkgs.lib;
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
  strata = pkgs.symlinkJoin {
    name = "strata";
    paths = [ current-layer layer-toggle layer-cycle layer-autohide tile-ratio hypr-layout hypr-layout-menu ];
    postBuild = ''
      mkdir -p "$out/share/strata"
      cp -r ${../core} "$out/share/strata/core"
      cp -r ${../layouts} "$out/share/strata/layouts"
    '';
  };
in { inherit strata current-layer layer-toggle layer-cycle layer-autohide tile-ratio hypr-layout hypr-layout-menu; }
