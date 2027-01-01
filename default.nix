# This file describes your repository contents.
# It should return a set of nix derivations
# and optionally the special attributes `lib`, `modules` and `overlays`.
# It should NOT import <nixpkgs>. Instead, you should take pkgs as an argument.
# Having pkgs default to <nixpkgs> is fine though, and it lets you use short
# commands such as:
#     nix-build -A mypackage

{
  pkgs ? import <nixpkgs> { },
}:
let
  inherit (pkgs) lib;

  # A directory with default.nix is one package. Other directories are namespaces.
  loadDirectory =
    directory: parentScope:
    let
      scope = parentScope // packages;
      callPackage = pkgs.newScope scope;
      packages = lib.concatMapAttrs (
        name: type:
        let
          path = directory + "/${name}";
        in
        if type == "directory" then
          {
            ${name} =
              if builtins.pathExists (path + "/default.nix") then
                callPackage path { }
              else
                lib.recurseIntoAttrs (loadDirectory path scope);
          }
        else if type == "regular" && lib.hasSuffix ".nix" name then
          { ${lib.removeSuffix ".nix" name} = callPackage path { }; }
        else
          { }
      ) (builtins.readDir directory);
    in
    packages;

  # pot requires an older nixpkgs.
  packages = removeAttrs (loadDirectory ./pkgs { }) [ "pot" ];
in
packages
// {
  lib = import ./lib { inherit pkgs; };
  modules = import ./modules;
  overlays = import ./overlays;
}
