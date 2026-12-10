{ self }:
{
  sub-store = import ./sub-store.nix { inherit self; };
}
