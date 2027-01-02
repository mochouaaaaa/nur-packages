# mochouaaaaa/nur-packages

A [NUR](https://github.com/nix-community/NUR) repository providing Nix packages and a Home Manager module for Sub-Store.

[![Build and populate cache](https://github.com/mochouaaaaa/nur-packages/actions/workflows/build.yml/badge.svg)](https://github.com/mochouaaaaa/nur-packages/actions/workflows/build.yml)

## Packages

| Attribute | Upstream / description |
| --- | --- |
| `dns-rules` | [Loyalsoldier/v2ray-rules-dat](https://github.com/Loyalsoldier/v2ray-rules-dat) rule sets |
| `jetbra-free` | JetBrains plugin service |
| `sub-store` | [Sub-Store](https://github.com/sub-store-org/Sub-Store) |
| `v2dat` | [v2dat](https://github.com/urlesistiana/v2dat), a V2Ray data package utility |
| `v2ray-geoip` | [v2fly/geoip](https://github.com/v2fly/geoip) |
| `rime.lmdg` | [RIME-LMDG](https://github.com/amzxyz/RIME-LMDG) |
| `rime.wanxiang` | [Rime Wanxiang](https://github.com/amzxyz/rime_wanxiang) |
| `fonts.monaco` | Monaco Nerd Font |
| `kdeExtensions.kde-control-station` | [KDE Control Station](https://github.com/EliverLara/kde-control-station) |
| `kdeExtensions.kpple-menu` | [Kpple Menu](https://github.com/ChrTall/kppleMenu) |
| `kdeExtensions.net-speed` | [Plasma NetSpeed](https://github.com/dfaust/plasma-applet-netspeed-widget) |
| `kdeExtensions.plasma-darwer` | [Plasma Drawer](https://github.com/p-connor/plasma-drawer) |
| `kdeExtensions.applet-window-title` | [Window Title applet](https://github.com/dhruv8sh/plasma6-window-title-applet) |
| `kdeExtensions.resources-monitor` | [Resources Monitor](https://github.com/orblazer/plasma-applet-resources-monitor) |
| `kdeExtensions.thermal-monitor` | [Thermal Monitor](https://github.com/olib14/thermalmonitor) |

## NUR

Add the NUR flake input and its overlay to a NixOS configuration to access packages under `pkgs.nur.repos.mochouaaaaa`:

```nix
{
  inputs.nur.url = "github:nix-community/NUR";
}
```

```nix
{ inputs, pkgs, ... }:
{
  nixpkgs.overlays = [ inputs.nur.overlays.default ];

  environment.systemPackages = [
    pkgs.nur.repos.mochouaaaaa.sub-store
    pkgs.nur.repos.mochouaaaaa.rime.wanxiang
  ];
}
```

## Flake

Add this repository as a flake input:

```nix
{
  inputs.my-nur.url = "github:mochouaaaaa/nur-packages";
}
```

Access packages through `legacyPackages`:

```nix
{ inputs, pkgs, ... }:
let
  nur = inputs.my-nur.legacyPackages.${pkgs.stdenv.hostPlatform.system};
in
{
  home.packages = [ nur.sub-store nur.rime.wanxiang nur.fonts.monaco ];
}
```

Run or install an executable package directly:

```sh
nix run github:mochouaaaaa/nur-packages#sub-store
nix profile install github:mochouaaaaa/nur-packages#sub-store
```

### Overlay

The flake exports `overlays.default`. Packages are available directly under `pkgs`:

```nix
{ inputs, pkgs, ... }:
{
  nixpkgs.overlays = [ inputs.my-nur.overlays.default ];
  environment.systemPackages = [ pkgs.sub-store pkgs.rime.wanxiang ];
}
```

### Home Manager modules

Import `homeModules.winc` to install Winc and use an existing configuration
directory, including keyboard shortcuts in `config.json` and files under `shell/`.

```nix
{ config, inputs, ... }:
{
  imports = [ inputs.my-nur.homeModules.winc ];

  programs.winc = {
    enable = true;
    configDirectory = "${config.home.homeDirectory}/dotfiles/winc";
  };
}
```

An absolute string links the live directory at `$XDG_CONFIG_HOME/winc`. Edits
made in Winc are saved to that directory. If your files already live at
`$XDG_CONFIG_HOME/winc`, setting only `enable = true` uses them in place.

For configuration tracked alongside your flake, use `configDirectory = ./winc;`
to deploy the directory recursively from the Nix store. To generate just
`config.json`, set `programs.winc.settings` instead.

To keep shortcut bindings in a separate JSON file, load that file as the
value of `keyboard.shortcuts` in your Home Manager configuration:

```nix
programs.winc = {
  enable = true;
  settings = {
    keyboard.keymap = "vscode";
    keyboard.shortcuts = builtins.fromJSON (builtins.readFile ./shortcuts.json);
    format.onSave = true;
  };
};
```

Here `shortcuts.json` contains the action-to-bindings map. Home Manager
writes the combined settings to `winc/config.json`.

```json
{
  "addCursorAbove": ["shift+alt+up", "alt+meta+up"],
  "addCursorBelow": ["shift+alt+down", "alt+meta+down"]
}
```

`homeModules.sub-store` manages Sub-Store as a systemd user service on Linux:

```nix
{ inputs, ... }:
{
  imports = [ inputs.my-nur.homeModules.sub-store ];

  services.sub-store = {
    enable = true;
    host = "127.0.0.1";
    port = 3000;
    # Defaults to "${config.xdg.stateHome}/sub-store".
    environment.SUB_STORE_BACKEND_SYNC_CRON = "0 0 * * *";
  };
}
```

`homeModules.kde-extensions` installs selected KDE Plasma extensions through
`home.packages`:

```nix
{ inputs, ... }:
{
  imports = [ inputs.my-nur.homeModules.kde-extensions ];

  kdeExtensions = {
    kpple-menu.enable = true;
    net-speed.enable = true;
  };
}
```

All extension options default to `false`. The available options match the
`kdeExtensions` package attributes listed above.

### NixOS module

Import `nixosModules.mosdns` and configure MosDNS through structured plugin
groups. The default load order is `rules → upstreams → cache-ecs → fallback
→ sequences → query → filters → response → pre_sequence → UDP/TCP servers`.
Use `services.mosdns.pluginOrder` to load selected groups first. Remaining groups follow in the default order. Plugins within a
group keep their list order. Across modules, use `lib.mkBefore` or `lib.mkAfter`
to order contributions to the same group.

```nix
{ inputs, ... }:
{
  imports = [ inputs.my-nur.nixosModules.mosdns ];

  services.mosdns = {
    enable = true;
    listen = "127.0.0.1:5335";
    pluginOrder = [ "upstreams" "sequences" ];
    settings = {
      upstreams = [
        {
          tag = "upstream";
          type = "forward";
          args.upstreams = [ { addr = "9.9.9.9"; } ];
        }
      ];
      sequences = [
        {
          tag = "sequence";
          type = "sequence";
          args = [ { exec = "$upstream"; } ];
        }
      ];
    };
  };
}
```

The UDP and TCP server plugins are generated automatically after the configured
groups. Both listen on `services.mosdns.listen` and use the plugin tagged
`sequence` as their entry point. To supply the complete list, including your
own listeners, set `services.mosdns.settings.plugins` directly.

`services.mosdns.package` defaults to `pkgs.mosdns`. Relative paths in the
MosDNS configuration resolve under `/var/lib/mosdns`.

## Binary cache

Add the Cachix substituter and public key to the Nix configuration:

```nix
nix.settings = {
  extra-substituters = [ "https://mochouaaaaa.cachix.org" ];
  extra-trusted-public-keys = [
    "mochouaaaaa.cachix.org-1:/enIIKfFu959KLIDs0OOHBd9EjnMt53b62Jr2oatV34="
  ];
};
```
