{
  description = "Strata: compositional Hyprland workspaces";
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  inputs.home-manager = {
    url = "github:nix-community/home-manager";
    inputs.nixpkgs.follows = "nixpkgs";
  };
  outputs = { self, nixpkgs, home-manager }: let
    systems = [ "x86_64-linux" "aarch64-linux" ];
    eachSystem = nixpkgs.lib.genAttrs systems;
  in {
    homeManagerModules.default = import ./integrations/home-manager.nix;
    homeManagerModules.strata = self.homeManagerModules.default;
    packages = eachSystem (system: let
      pkgs = import nixpkgs { inherit system; };
      p = import ./nix/packages.nix { inherit pkgs; };
    in p // { default = p.strata; });
    checks = eachSystem (system: let
      pkgs = import nixpkgs { inherit system; };
      hm = home-manager.lib.homeManagerConfiguration {
        inherit pkgs;
        modules = [ self.homeManagerModules.default {
          home.username = "tester";
          home.homeDirectory = "/home/tester";
          home.stateVersion = "25.11";
          programs.strata = {
            enable = true;
            grid.enable = true;
            secondary.names = [ "music" "custom" ];
            floatingBinding = null;
            resize.presets = [ "1/2" "3/4" ];
          };
        } ];
      };
    in {
      unit = pkgs.runCommand "strata-unit" {
        nativeBuildInputs = with pkgs; [ bash lua jq gawk coreutils gnugrep gnused python3 ];
      } ''
        cp -r ${self} src
        chmod -R u+w src
        cd src
        bash tests/run.sh
        touch "$out"
      '';
      home-manager = hm.activationPackage;
    } // nixpkgs.lib.optionalAttrs (system == "x86_64-linux") {
      vm = import ./tests/vm.nix { inherit pkgs; };
    });
  };
}
