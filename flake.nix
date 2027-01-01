{
  description = "My personal NUR repository";
  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
  outputs =
    { self, nixpkgs }:
    let
      forAllSystems = nixpkgs.lib.genAttrs nixpkgs.lib.systems.flakeExposed;
    in
    {
      formatter = forAllSystems (system: nixpkgs.legacyPackages.${system}.nixfmt-tree);

      legacyPackages = forAllSystems (
        system:
        import ./default.nix {
          pkgs = import nixpkgs { inherit system; };
        }
      );

      packages = forAllSystems (
        system:
        nixpkgs.lib.filterAttrs (
          _: value:
          nixpkgs.lib.isDerivation value
          || (nixpkgs.lib.isAttrs value && (value.recurseForDerivations or false))
        ) self.legacyPackages.${system}
      );
      overlays.default = import ./overlay.nix;
      # nixosModules = import ./nixos-modules;
      homeModules = import ./home-modules { inherit self; };
      # darwinModules = import ./darwin-modules;
      # flakeModules = import ./flake-modules;
    };
}
