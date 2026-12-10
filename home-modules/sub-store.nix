{ self }:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.sub-store;
  escapeSpecifiers = lib.replaceStrings [ "%" ] [ "%%" ];
  environment = {
    SUB_STORE_FRONTEND_BACKEND_PATH = "/";
  }
  // cfg.environment
  // {
    SUB_STORE_BACKEND_API_HOST = cfg.host;
    SUB_STORE_BACKEND_API_PORT = toString cfg.port;
    SUB_STORE_DATA_BASE_PATH = cfg.dataDirectory;
  };
in
{
  options.services.sub-store = {
    enable = lib.mkEnableOption "Sub-Store";

    package = lib.mkOption {
      type = lib.types.package;
      default = self.legacyPackages.${pkgs.stdenv.hostPlatform.system}.sub-store;
      defaultText = lib.literalExpression "self.legacyPackages.\${pkgs.stdenv.hostPlatform.system}.sub-store";
      description = "The Sub-Store package to run.";
    };

    host = lib.mkOption {
      type = lib.types.str;
      default = "127.0.0.1";
      description = "The address on which the Sub-Store API listens.";
    };

    port = lib.mkOption {
      type = lib.types.port;
      default = 3000;
      description = "The port on which the Sub-Store API listens.";
    };

    dataDirectory = lib.mkOption {
      type = lib.types.str;
      default = "${config.xdg.stateHome}/sub-store";
      defaultText = lib.literalExpression ''"''${config.xdg.stateHome}/sub-store"'';
      description = "Absolute path to the directory for Sub-Store data.";
    };

    environment = lib.mkOption {
      type = lib.types.attrsOf lib.types.str;
      default = { };
      example = {
        SUB_STORE_BACKEND_SYNC_CRON = "0 0 * * *";
      };
      description = ''
        Additional environment variables passed to Sub-Store.
        `SUB_STORE_FRONTEND_BACKEND_PATH` defaults to `/` and accepts a URL path starting with `/`.
        The host, port, and data directory options set their respective variables.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = pkgs.stdenv.hostPlatform.isLinux;
        message = "services.sub-store requires Linux with a systemd user manager.";
      }
      {
        assertion = lib.hasPrefix "/" cfg.dataDirectory;
        message = "services.sub-store.dataDirectory must be an absolute path.";
      }
      {
        assertion = lib.hasPrefix "/" environment.SUB_STORE_FRONTEND_BACKEND_PATH;
        message = "services.sub-store.environment.SUB_STORE_FRONTEND_BACKEND_PATH must start with '/'.";
      }
    ];

    systemd.user.services.sub-store = {
      Unit = {
        Description = "Sub-Store subscription management service";
        After = [ "network.target" ];
      };

      Service = {
        ExecStartPre = "${lib.getExe' pkgs.coreutils "mkdir"} ${
          lib.hm.strings.escapeSystemdExecArgs [
            "-p"
            "--"
            cfg.dataDirectory
          ]
        }";
        ExecStart = lib.getExe cfg.package;
        UMask = "0077";
        Restart = "on-failure";
        RestartSec = "5s";
        Environment = lib.mapAttrsToList (
          name: value: builtins.toJSON (escapeSpecifiers "${name}=${value}")
        ) environment;
      };

      Install.WantedBy = [ "default.target" ];
    };
  };
}
