{ config, ... }:
let
  dnsIp = config.nether.hosts.net-control;
in
{
  networking.nameservers = [ dnsIp ];
  networking.resolvconf.extraConfig = ''
    resolv_conf_local_only=NO
    name_servers='${dnsIp}'
  '';
  services.resolved.settings.Resolve.FallbackDNS = [ ];
}
