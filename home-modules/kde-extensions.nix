{ self }:
{ config, lib, pkgs, ... }:
let
  packages = self.legacyPackages.${pkgs.stdenv.hostPlatform.system}.kdeExtensions;
  cfg = config.kdeExtensions;
  enabledPackages = lib.mapAttrsToList (name: extension: packages.${name}) (
    lib.filterAttrs (_: extension: extension.enable) cfg
  );
in
{
  options.kdeExtensions = lib.mapAttrs (
    name: _: {
      enable = lib.mkEnableOption "the ${name} KDE Plasma extension";
    }
  ) packages;

  config.home.packages = enabledPackages;
}
