{ self }:
{
  kde-extensions = import ./kde-extensions.nix { inherit self; };
  sub-store = import ./sub-store.nix { inherit self; };
}
