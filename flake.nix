{
  description = "My personal NUR repository";
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    haumea = {
      url = "github:nix-community/haumea/v0.2.2";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
  outputs =
    {
      self,
      nixpkgs,
      haumea,
    }:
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

      nixosModules = haumea.lib.load {
        src = ./nixos-modules;
        loader = haumea.lib.loaders.path;
      };

      homeModules = haumea.lib.load {
        src = ./home-modules;
        loader = _: path: import path { inherit self; };
      };

      # darwinModules = import ./darwin-modules;
      # flakeModules = import ./flake-modules;
    };
}
