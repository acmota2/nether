{ config, ... }:
let
  inherit (config.nether) hosts;
  servicesControl = "services-control.${config.nether.host.domain}";
in
{
  nether.ingress.routes = {
    auth = {
      host = "127.0.0.1";
      port = 9000;
      websockets = true;
    };
    beszel = {
      host = "127.0.0.1";
      port = 8090;
      websockets = true;
    };
    git = {
      host = hosts.git;
      port = 3000;
    };
    git-new = {
      host = servicesControl;
      port = 3000;
    };
    infisical = {
      host = hosts.infisical;
      port = 8080;
    };
    infisical-new = {
      host = servicesControl;
      port = 8080;
    };
    omv = {
      host = hosts.omv;
      port = 80;
    };
    pelican = {
      host = hosts.pelican;
      port = 80;
    };
    pelican-new = {
      host = servicesControl;
      port = 80;
    };
    pi-hole = {
      host = "127.0.0.1";
      port = 8080;
      websockets = false;
    };
    pve-apps = {
      host = hosts."pve-apps";
      port = 8006;
      tls = true;
      tlsVerify = false;
    };
    pve-infra = {
      host = hosts."pve-infra";
      port = 8006;
      tls = true;
      tlsVerify = false;
    };
    wg = {
      host = hosts.wg;
      port = 10086;
    };
  };
}
