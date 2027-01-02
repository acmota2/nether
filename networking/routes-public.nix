{ config, ... }:
{
  nether.ingress-public.routes = {
    auth = {
      host = "127.0.0.1";
      port = 9000;
      websockets = true;
      # Tiered rate limiting (zones defined in nginx-public/default.nix):
      # static assets get only a high backstop and are cached; the token
      # endpoint and flow-executor get the strict zone on POSTs (keyed via
      # $public_auth_strict_key; GETs skip it) plus the general zone for all
      # methods. Everything else uses public_auth via location /.
      extraLocations = {
        "/static/" = {
          proxyPass = "http://127.0.0.1:9000";
          limitReq = "zone=public_static burst=300 nodelay";
          extraConfig = ''
            proxy_cache auth_static_cache;
            proxy_cache_lock on;
            proxy_cache_valid 200 1h;
            proxy_cache_use_stale error timeout updating;
            expires 1h;
          '';
        };
        "= /application/o/token/" = {
          proxyPass = "http://127.0.0.1:9000";
          limitReq = "zone=public_auth_strict burst=10 nodelay";
          extraConfig = "limit_req zone=public_auth burst=120 nodelay;";
        };
        "~ ^/api/v3/flows/executor/" = {
          proxyPass = "http://127.0.0.1:9000";
          proxyWebsockets = true;
          limitReq = "zone=public_auth_strict burst=10 nodelay";
          extraConfig = "limit_req zone=public_auth burst=120 nodelay;";
        };
      };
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
        "/static/" = {
          proxyPass = "http://127.0.0.1:9000";
          extraConfig = ''
            proxy_cache_valid 200 1h;
          '';
        };
        "/relay" = {
          # Relay terminates TLS itself on relayPort; upstream is HTTPS.
          proxyPass = "https://127.0.0.1:${toString config.nether.netbird.relayPort}";
          proxyWebsockets = true;
          extraConfig = ''
            proxy_ssl_verify off;
            proxy_socket_keepalive on;
          '';
        };
      };
    };
  };
}
