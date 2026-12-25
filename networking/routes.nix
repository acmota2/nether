{ config, ... }:
let
  inherit (config.nether) hosts service-hosts;
  servicesControl = hosts.services-control;
  servicesControlService = service-hosts.services-control;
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
    infisical = {
      host = servicesControl;
      port = 8080;
    };
    nas-admin = {
      host = service-hosts.nas-control;
      port = 9090;
      tls = true;
      tlsVerify = false;
      websockets = true;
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
  };
}
