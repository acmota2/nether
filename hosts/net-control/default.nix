{ config, ... }: {
  nether = {
    host.name = "net-control";

    ingress.routes = {
      auth = {
        host = "127.0.0.1";
        port = 9000;
        websockets = true;
      };
      git = {
        host = "192.168.1.11";
        port = 3000;
      };
      infisical = {
        host = "192.168.1.10";
        port = 8080;
      };
      netbird = {
        root = config.services.netbird.server.dashboard.finalDrv;
        extraConfig = "error_page 404 /404.html;";
        extraLocations = {
          "/" = {
            tryFiles = "$uri $uri.html $uri/ =404";
          };
          "= /404.html" = {
            extraConfig = "internal;";
          };
          "/api" = {
            proxyPass = "http://127.0.0.1:${toString config.services.netbird.server.management.port}";
          };
          "/management.ManagementService/" = {
            extraConfig = ''
              client_body_timeout 1d;
              grpc_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
              grpc_pass grpc://127.0.0.1:${toString config.services.netbird.server.management.port};
              grpc_read_timeout 1d;
              grpc_send_timeout 1d;
              grpc_socket_keepalive on;
            '';
          };
          "/signalexchange.SignalExchange/" = {
            extraConfig = ''
              client_body_timeout 1d;
              grpc_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
              grpc_pass grpc://127.0.0.1:${toString config.services.netbird.server.signal.port};
              grpc_read_timeout 1d;
              grpc_send_timeout 1d;
              grpc_socket_keepalive on;
            '';
          };
          "/relay" = {
            proxyPass = "http://127.0.0.1:33080";
            proxyWebsockets = true;
          };
        };
      };
      omv = {
        host = "192.168.1.2";
        port = 80;
      };
      pelican = {
        host = "192.168.1.6";
        port = 80;
      };
      pi-hole = {
        host = "127.0.0.1";
        port = 8080;
        websockets = false;
      };
      pve-apps = {
        host = "192.168.1.222";
        port = 8006;
        tls = true;
        tlsVerify = false;
      };
      pve-infra = {
        host = "192.168.1.223";
        port = 8006;
        tls = true;
        tlsVerify = false;
      };
      wg = {
        host = "192.168.1.3";
        port = 10086;
      };
    };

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

  imports = [
    ../../disks/disko
    ../../networking/acme
    ../../networking/netbird
    ../../networking/nginx
    ../../networking/pi-hole
    ../../services/authentik
    ../../virtualization
    ./hardware.nix
  ];
}
