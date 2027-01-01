# mochouaaaaa/nur-packages

个人 [NUR](https://github.com/nix-community/NUR) 仓库，提供 Nix 包、overlay 和
Home Manager 模块。

## 包列表

| 属性路径                     | 用途                                                                                                                                              |
| ---------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------- |
| `v2dat`                      | v2ray 数据文件工具                                                                                                                                |
| `jetbra-free`                | JetBrains 插件服务                                                                                                                                |
| `dns-rules`                  | DNS 规则集                                                                                                                                        |
| `v2ray-geoip`                | v2ray GeoIP 数据                                                                                                                                  |
| `sub-store`                  | Sub-Store 服务                                                                                                                                    |
| `rime.lmdg`、`rime.wanxiang` | Rime 输入方案                                                                                                                                     |
| `fonts.monaco`               | Monaco 字体                                                                                                                                       |
| `kdeExtensions.*`            | KDE Plasma 扩展：`kde-control-station`、`kpple-menu`、`net-speed`、`plasma-darwer`、`applet-window-title`、`resources-monitor`、`thermal-monitor` |

## Flake 使用

在系统 flake 的 `inputs` 中添加：

```nix
inputs.nur.url = "github:mochouaaaaa/nur-packages";
```

直接安装包，例如在 Home Manager 配置中：

```nix
{ inputs, pkgs, ... }:
let
  nur = inputs.nur.legacyPackages.${pkgs.stdenv.hostPlatform.system};
in
{
  home.packages = [ nur.sub-store nur.rime.wanxiang nur.fonts.monaco ];
}
```

也可以通过 `nix profile install` 安装：

```sh
nix profile install github:mochouaaaaa/nur-packages#sub-store
```

## Cachix 二进制缓存

添加缓存地址和公钥，Nix 会优先从缓存获取本仓库已构建的包：

```nix
{
  nix.settings.substituters = [ "https://mochouaaaaa.cachix.org" ];
  nix.settings.trusted-public-keys = [
    "mochouaaaaa.cachix.org-1:/enIIKfFu959KLIDs0OOHBd9EjnMt53b62Jr2oatV34="
  ];
}
```

NixOS 可将这段配置放入系统配置；启用 flakes 的 Home Manager 用户也可放入其 Nix
配置。

## Home Manager：Sub-Store 服务

本仓库导出 `homeModules.sub-store`。将模块加入 Home Manager 配置，并启用服务：

```nix
{ inputs, ... }:
{
  imports = [ inputs.nur.homeModules.sub-store ];

  services.sub-store = {
    enable = true;
    host = "127.0.0.1";
    port = 3000;
    # dataDirectory 默认为 ${config.xdg.stateHome}/sub-store
  };
}
```

`services.sub-store.environment` 可设置额外环境变量；例如：

```nix
services.sub-store.environment.SUB_STORE_BACKEND_SYNC_CRON = "0 0 * * *";
```

该模块要求 Linux 和 systemd user manager。

## Overlay 使用

不使用整个 NUR 包集时，可直接导入仓库根目录的 `overlay.nix`：

```nix
{ inputs, ... }:
{
  nixpkgs.overlays = [ (import inputs.nur) ];
}
```

导入后可通过 `pkgs` 访问顶层包，例如
`pkgs.sub-store`、`pkgs.v2dat`。分组包仍按属性路径访问，例如
`pkgs.rime.wanxiang`。
