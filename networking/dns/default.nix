{ config, lib, ... }:
let
  dnsIp = config.nether.hosts.net-control;
in
{
  networking.nameservers = lib.mkDefault [
    dnsIp
    "1.1.1.1"
  ];
  networking.resolvconf.extraConfig = lib.mkDefault ''
    resolv_conf_local_only=NO
    name_servers='${dnsIp} 1.1.1.1'
  '';
}
