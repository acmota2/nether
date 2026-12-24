{ config, lib, ... }:
let
  inherit (config.nether) ingress;

  hosts = {
    a = {
      "nether" = lib.removeAttrs config.nether.hosts [ "mc" ] // {
        git = config.nether.service-hosts.services-control;
      };

      "." = {
        "mc" = config.nether.hosts.mc;
      };
    };
  };
  inherit (hosts) a;
  publicHosts = lib.mapAttrsToList (
    _: endpoint: "${config.nether.ingress-public.address} ${endpoint.fqdn}"
  ) config.nether.endpoints-public;
  topHost = config.nether.domain;
  mkFqdn =
    base: record: if base == "." then "${record}.${topHost}" else "${record}.${base}.${topHost}";
in
{
  # sops.secrets = {
  #   pihole-pwhash = {
  #     sopsFile = ../../secrets/pihole.yaml;
  #     format = "yaml";
  #     key = "pwhash";
  #   };

  #   pihole-app-pwhash = {
  #     sopsFile = ../../secrets/pihole.yaml;
  #     format = "yaml";
  #     key = "app_pwhash";
  #   };
  # };
  networking.nameservers = [
    "127.0.0.1"
    "1.1.1.1"
  ];
  networking.resolvconf.extraConfig = ''
    resolv_conf_local_only=NO
    name_servers='127.0.0.1 1.1.1.1'
  '';

  services = {
    pihole-web = {
      enable = true;
      hostName = config.nether.endpoints.pi-hole.fqdn;
      ports = [ "${toString config.nether.endpoints.pi-hole.port}o" ];
    };

    pihole-ftl = {
      enable = true;

      openFirewallDNS = true;
      queryLogDeleter.enable = true;

      settings = {
        dhcp.active = false;
        domain = topHost;
        domainNeeded = true;
        expandHosts = true;

        dns = {
          interface = "enp2s0f0";
          listeningMode = "BIND";
          hosts =
            lib.concatLists (
              lib.mapAttrsToList (
                base: records: lib.mapAttrsToList (record: ip: "${ip} ${mkFqdn base record}") records
              ) a
            )
            ++ publicHosts;

          upstreams = [
            "1.1.1.1"
            "1.0.0.1"
          ];
        };

        misc = {
          dnsmasq_lines = [
            "address=/${ingress.domain}/${ingress.address}"
          ];
          # external-dns writes records via the Pi-hole API.
          readOnly = false;
        };
      };
    };

    resolved.settings.Resolve = {
      DNSStubListener = false;
      MulticastDNS = false;
    };
  };

  systemd.services.pihole-ftl = {
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];
  };
}
