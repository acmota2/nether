{ config, ... }:
{
  nether = {
    host = {
      name = "net-control";
      is-laptop = true;
    };

    ingress-public.address = "192.168.1.253";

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

  networking = {
    useDHCP = false;
    useNetworkd = true;
    networkmanager.enable = false;
  };

  systemd.network.networks."10-enp2s0f0" = {
    matchConfig.Name = "enp2s0f0";
    networkConfig.DHCP = "ipv4";
    address = [
      "192.168.1.4/24"
      "${config.nether.ingress-public.address}/24"
    ];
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
