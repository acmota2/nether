{ config, lib, ... }:
let
  network = config.nether.network;
  prefixLength = toString network.prefix-length;
  addresses = [
    "${network.static-ip}/${prefixLength}"
  ]
  ++ lib.optional (network.service-ip != null) "${network.service-ip}/${prefixLength}";
in
{
  networking.hostName = config.nether.host.name;

  networking = {
    enableIPv6 = false;
    useDHCP = false;
    useNetworkd = true;
    networkmanager.enable = false;
  };

  systemd.network.networks."10-nether-static" = {
    matchConfig.Name = network.interface;
    networkConfig = {
      DHCP = "no";
      IPv6AcceptRA = false;
      LinkLocalAddressing = false;
      DNS = [ config.nether.hosts.net-control ];
    };
    routes = [ { Gateway = network.gateway; } ];
    address = addresses;
  };
}
