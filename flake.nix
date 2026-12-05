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
    formatter = eachSystem (system: nixpkgs.legacyPackages.${system}.nixfmt);
    devShells = eachSystem (system: let
      pkgs = nixpkgs.legacyPackages.${system};
    in {
      default = pkgs.mkShell {
        packages = with pkgs; [
          lua lua-language-server stylua shellcheck shfmt bash-language-server
          nixfmt statix deadnix nil python3 ruff pyright jq gawk
          actionlint git pre-commit
        ];
      };
    });
    checks = eachSystem (system: let
      pkgs = import nixpkgs { inherit system; };
      hm = home-manager.lib.homeManagerConfiguration {
        inherit pkgs;
        modules = [ self.homeManagerModules.default {
          home = {
            username = "tester";
            homeDirectory = "/home/tester";
            stateVersion = "25.11";
          };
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
      lint = pkgs.runCommand "strata-lint" {
        nativeBuildInputs = with pkgs; [ shellcheck statix deadnix ruff actionlint git ];
      } ''
        cp -r ${self} src
        cd src
        bash tests/lint.sh
        touch "$out"
      '';
    } // nixpkgs.lib.optionalAttrs (system == "x86_64-linux") {
      vm = import ./tests/vm.nix { inherit pkgs; };
    });
  };
}
