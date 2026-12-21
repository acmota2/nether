{ config, ... }: {
  nether = {
    host = {
      name = "net-control";
      is-laptop = true;
    };

    ingress.routes.netbird = {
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
          proxyPass = "http://127.0.0.1:${toString config.nether.netbird.relayPort}";
          proxyWebsockets = true;
        };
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
    ../../observability/beszel/hub.nix
    ../../services/authentik
    ../../virtualization
    ./hardware.nix
  ];
}
