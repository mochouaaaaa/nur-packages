{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.mosdns;
  yaml = pkgs.formats.yaml { };
  pluginGroups = [
    "rules"
    "upstreams"
    "cache-ecs"
    "fallback"
    "sequences"
    "query"
    "filters"
    "response"
    "pre_sequence"
  ];
  mkPluginListOption =
    description:
    lib.mkOption {
      type = lib.types.listOf (lib.types.attrsOf yaml.type);
      default = [ ];
      inherit description;
    };
  groupOrder = cfg.pluginOrder ++ lib.subtractLists cfg.pluginOrder pluginGroups;
  groupedPlugins = lib.concatMap (name: cfg.settings.${name}) groupOrder;
  listeners =
    map
      (type: {
        inherit type;
        args = {
          entry = "sequence";
          inherit (cfg) listen;
        };
      })
      [
        "udp_server"
        "tcp_server"
      ];
  configFile = yaml.generate "mosdns.yaml" (removeAttrs cfg.settings pluginGroups);
in
{
  options.services.mosdns = {
    enable = lib.mkEnableOption "MosDNS";
    package = lib.mkPackageOption pkgs "mosdns" { };
    listen = lib.mkOption {
      type = lib.types.str;
      default = "127.0.0.1:5335";
      description = "Address and port used by the generated UDP and TCP server plugins.";
    };
    pluginOrder = lib.mkOption {
      type = lib.types.addCheck (lib.types.listOf (lib.types.enum pluginGroups)) (
        xs: xs == lib.unique xs
      );
      default = pluginGroups;
      description = "Load these groups first. Remaining groups follow in their default order.";
    };
    settings = lib.mkOption {
      default = { };
      description = "MosDNS configuration. Plugin groups are merged in pluginOrder.";
      type = lib.types.submodule {
        freeformType = yaml.type;
        options = {
          rules = mkPluginListOption "DNS matching and routing rules.";
          upstreams = mkPluginListOption "Upstream DNS servers and forwarding targets.";
          cache-ecs = mkPluginListOption "Cache and EDNS Client Subnet plugins.";
          fallback = mkPluginListOption "Fallback plugins.";
          sequences = mkPluginListOption "Named execution sequences.";
          query = mkPluginListOption "Query-stage processing plugins.";
          filters = mkPluginListOption "Domain, IP, or query/response filter plugins.";
          response = mkPluginListOption "Response-stage processing plugins.";
          pre_sequence = mkPluginListOption "Pre-sequence processing plugins.";
          plugins = lib.mkOption {
            type = lib.types.listOf (lib.types.attrsOf yaml.type);
            default = groupedPlugins ++ lib.optionals (groupedPlugins != [ ]) listeners;
            description = "Ordered MosDNS plugins. Defaults to the configured groups followed by UDP and TCP listeners when groups are used.";
          };
        };
      };
    };
  };

  config = lib.mkIf cfg.enable {
    systemd.services.mosdns = {
      description = "MosDNS resolver";
      after = [ "network.target" ];
      before = [ "nss-lookup.target" ];
      wants = [ "nss-lookup.target" ];
      wantedBy = [ "multi-user.target" ];
      serviceConfig = {
        ExecStart = "${lib.getExe cfg.package} start -d /var/lib/mosdns -c ${configFile}";
        DynamicUser = true;
        StateDirectory = "mosdns";
        AmbientCapabilities = [ "CAP_NET_BIND_SERVICE" ];
        CapabilityBoundingSet = [ "CAP_NET_BIND_SERVICE" ];
        Restart = "on-failure";
      };
    };
  };
}
