let
  pkgs = import <nixpkgs> { };
  inherit (pkgs) lib;

  collect =
    prefix: attrs:
    lib.concatMap (
      name:
      let
        value = attrs.${name};
        attr = prefix + name;
        script = value.passthru.updateScript or null;
        args = lib.toList script;
        executable = toString (builtins.head args);
      in
      if lib.isDerivation value then
        if value.passthru.autoUpdate or false then
          [
            {
              inherit attr;
              command = [
                "nix-update"
                attr
              ];
            }
          ]
        else if script != null && args != [ ] then
          [
            {
              inherit attr;
              # Local scripts edit files beside themselves, so retain their checkout paths.
              command = [
                (if executable == lib.getExe pkgs.nix-update then "nix-update" else executable)
              ]
              ++ builtins.tail args
              ++ [ attr ];
            }
          ]
        else
          [ ]
      else if value.recurseForDerivations or false then
        collect (attr + ".") value
      else
        [ ]
    ) (builtins.attrNames attrs);
in
collect "" (import ../../default.nix { inherit pkgs; })
