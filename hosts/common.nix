{ inputs, ... }:
{
  imports = [
    inputs.quadlet-nix.nixosModules.quadlet
    ../default.nix
    ../users
  ];
}
