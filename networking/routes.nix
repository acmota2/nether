{ config, ... }:
let
  inherit (config.nether) hosts service-hosts;
  servicesControl = hosts.services-control;
  servicesControlService = service-hosts.services-control;

  # PVE route config from PVE wiki (Web Interface Via Nginx Proxy), plus
  # Host = backend IP: with the vhost name as Host, console handshakes
  # stall ~1 min and ticket-expire (401); direct IP is instant.
  mkPve = host: {
    inherit host;
    port = 8006;
    tls = true;
    tlsVerify = false;
    extraLocations."/" = {
      proxyPass = "https://${host}:8006";
      proxyWebsockets = true;
      recommendedProxySettings = false;
      extraConfig = ''
        proxy_ssl_verify off;
        proxy_set_header Host ${host};
        proxy_buffering off;
        proxy_connect_timeout 3600s;
        proxy_send_timeout 3600s;
        proxy_read_timeout 3600s;
        send_timeout 3600s;
        client_max_body_size 0;
      '';
    };
  };
in
{
  nether.ingress.routes = {
    beszel = {
      host = "127.0.0.1";
      port = 8090;
      websockets = true;
    };
    git = {
      host = servicesControl;
      port = 3000;
    };
    git-old = {
      host = hosts."git-old";
      port = 3000;
    };
    infisical = {
      host = servicesControl;
      port = 8080;
    };
    infisical-old = {
      host = hosts."infisical-old";
      port = 8080;
    };
    nas-admin = {
      host = service-hosts.nas-control;
      port = 9090;
      websockets = true;
    };
    omv = {
      host = hosts.omv;
      port = 80;
    };
    pi-hole = {
      host = "127.0.0.1";
      port = 8080;
      websockets = false;
    };
    pufferpanel = {
      host = servicesControlService;
      port = 8080;
      websockets = true;
    };
    pve-apps = mkPve hosts."pve-apps";
    pve-infra = mkPve hosts."pve-infra";
    wg = {
      host = hosts.wg;
      port = 10086;
    };
  };
}
