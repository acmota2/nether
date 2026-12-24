{ ... }:
{
  nether = {
    host = {
      name = "net-control";
      is-laptop = true;
    };

    network.interface = "enp2s0f0";

    netbird.client.isLocalRoutingPeer = true;

    users = {
      net = {
        description = "Network user";
      };
      deploy = {
        description = "Deploy user";
        isDeploy = true;
      };
    };
  };

  imports = [
    ../../disks/disko
    ../../networking/acme
    ../../networking/netbird
    ../../networking/netbird/client.nix
    ../../networking/nginx
    ../../networking/nginx-public
    ../../networking/pi-hole
    ../../networking/routes-public.nix
    ../../observability/beszel/hub.nix
    ../../services/authentik
    ../../virtualization
    ./hardware.nix
  ];
}
