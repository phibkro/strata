{
  description = "Strata: compositional Hyprland workspaces";
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  outputs = { self, nixpkgs }: let
    systems = [ "x86_64-linux" "aarch64-linux" ];
    eachSystem = nixpkgs.lib.genAttrs systems;
  in {
    homeManagerModules.default = import ./integrations/home-manager.nix;
    homeManagerModules.strata = self.homeManagerModules.default;
    packages = eachSystem (system: let
      pkgs = import nixpkgs { inherit system; };
      p = import ./nix/packages.nix { inherit pkgs; };
    in p // { default = p.strata; });
  };
}
