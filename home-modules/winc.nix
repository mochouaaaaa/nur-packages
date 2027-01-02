{ self }:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.winc;
  json = pkgs.formats.json { };
in
{
  options.programs.winc = {
    enable = lib.mkEnableOption "Winc";
    package = lib.mkPackageOption self.legacyPackages.${pkgs.stdenv.hostPlatform.system} "winc" {
      pkgsText = "self.legacyPackages.${pkgs.stdenv.hostPlatform.system}";
    };
    configDirectory = lib.mkOption {
      type = lib.types.nullOr lib.types.path;
      default = null;
      description = ''
        Directory containing the Winc configuration. Use a Nix path to deploy
        its files recursively, or an absolute string to link a live directory.
      '';
    };
    settings = lib.mkOption {
      type = lib.types.attrsOf json.type;
      default = { };
      description = "Settings written to winc/config.json under the XDG configuration directory.";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.configDirectory == null || cfg.settings == { };
        message = "Choose either programs.winc.configDirectory or programs.winc.settings.";
      }
    ];
    home.packages = [ cfg.package ];
    xdg.configFile."winc" =
      lib.mkIf
        (cfg.configDirectory != null && toString cfg.configDirectory != "${config.xdg.configHome}/winc")
        {
          source =
            if builtins.isPath cfg.configDirectory then
              cfg.configDirectory
            else
              config.lib.file.mkOutOfStoreSymlink cfg.configDirectory;
          recursive = builtins.isPath cfg.configDirectory;
        };
    xdg.configFile."winc/config.json" = lib.mkIf (cfg.settings != { }) {
      text = builtins.toJSON cfg.settings;
    };
  };
}
