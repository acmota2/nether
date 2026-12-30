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
    "tech-blog-bucket.web" = {
      host = service-hosts.nas-control;
      port = 9000;
      websockets = false;
    };
    s3 = {
      host = service-hosts.nas-control;
      port = 9000;
      websockets = false;
      extraConfig = ''
        client_max_body_size 0;
        proxy_request_buffering off;
        proxy_buffering off;
      '';
    };
    s3-console = {
      host = service-hosts.nas-control;
      port = 9001;
      websockets = true;
      # Browser navigations go to the console UI; API calls to "/" (e.g. the
      # console's own signed S3 login check, Accept: */*) must pass through.
      extraLocations."= /" = {
        proxyPass = "http://${service-hosts.nas-control}:9001";
        proxyWebsockets = true;
        extraConfig = ''
          if ($http_accept ~* "text/html") {
            return 302 /rustfs/console/;
          }
        '';
      };
    };
  };
}
