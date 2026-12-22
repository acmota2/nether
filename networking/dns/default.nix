{ lib, ... }:
{
  networking.nameservers = lib.mkDefault [
    "192.168.1.4"
    "1.1.1.1"
  ];
  networking.resolvconf.extraConfig = lib.mkDefault ''
    resolv_conf_local_only=NO
    name_servers='192.168.1.4 1.1.1.1'
  '';
}
