{ inputs, ... }:
{
  imports = [
    inputs.quadlet-nix.nixosModules.quadlet
    ./laptop.nix
    ../default.nix
    ../networking/routes.nix
    ../networking/dns
    ../observability/beszel
    ../users
  ];
}
