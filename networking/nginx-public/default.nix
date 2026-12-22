{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (config.nether) ingress-public;
  endpoints = config.nether.endpoints-public;

  listenAddr = "${ingress-public.address}:443";

  mkLocation =
    locName: loc:
    let
      lines =
        lib.optional ((loc.tryFiles or null) != null) "try_files ${loc.tryFiles};"
        ++ lib.optional ((loc.limitReq or null) != null) "limit_req ${loc.limitReq};"
        ++ lib.optional ((loc.proxyPass or null) != null) ''
          proxy_pass ${loc.proxyPass};
          proxy_http_version 1.1;
          proxy_read_timeout 60s;
          proxy_send_timeout 60s;
          proxy_set_header Host $host;
          proxy_set_header X-Real-IP $remote_addr;
          proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
          proxy_set_header X-Forwarded-Proto $scheme;
          proxy_set_header X-Forwarded-Host $host;
        ''
        ++ lib.optional (loc.proxyWebsockets or false) ''
          proxy_set_header Upgrade $http_upgrade;
          proxy_set_header Connection $connection_upgrade;
        ''
        ++ lib.optional ((loc.extraConfig or null) != null) loc.extraConfig;
    in
    ''
      location ${locName} {
        ${lib.concatStringsSep "\n" lines}
      }
    '';

  mkRoute =
    name: route:
    let
      endpoint = endpoints.${name};
      scheme = if (route.tls or false) then "https" else "http";
      certDir = config.security.acme.certs.${endpoint.fqdn}.directory;
      host = route.host or null;
      port = route.port or null;
      rootDir = route.root or null;
      extraLocs = route.extraLocations or { };
      hasRootLocation = extraLocs ? "/";
      defaultLimitReq = if name == "auth" then "limit_req zone=public_auth burst=20 nodelay;" else "";
    in
    ''
      server {
        listen ${listenAddr} ssl;
        http2 on;
        server_name ${endpoint.fqdn};

        ssl_certificate ${certDir}/fullchain.pem;
        ssl_certificate_key ${certDir}/key.pem;

        ${lib.optionalString (rootDir != null) "root ${rootDir};"}

        ${lib.optionalString (host != null && port != null && !hasRootLocation) ''
          location / {
            ${defaultLimitReq}
            proxy_pass ${scheme}://${host}:${toString port};
            proxy_http_version 1.1;
            proxy_read_timeout 60s;
            proxy_send_timeout 60s;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
            proxy_set_header X-Forwarded-Host $host;
            proxy_set_header Upgrade $http_upgrade;
            proxy_set_header Connection $connection_upgrade;
            ${lib.optionalString ((route.tls or false) && !(route.tlsVerify or true)) "proxy_ssl_verify off;"}
          }
        ''}

        ${lib.concatStringsSep "\n" (lib.mapAttrsToList mkLocation extraLocs)}
        ${route.extraConfig or ""}
      }
    '';

  configFile = pkgs.writeText "nginx-public.conf" ''
    pid /run/nginx-public/nginx.pid;
    error_log /var/log/nginx-public/error.log warn;
    daemon off;
    worker_processes auto;

    events { worker_connections 1024; }

    http {
      include ${config.services.nginx.defaultMimeTypes};
      default_type application/octet-stream;
      access_log /var/log/nginx-public/access.log;
      server_tokens off;

      client_max_body_size 16m;
      client_body_temp_path /var/cache/nginx-public/client_temp;
      proxy_temp_path /var/cache/nginx-public/proxy_temp;
      sendfile on;
      keepalive_timeout 65;

      limit_req_zone $binary_remote_addr zone=public_auth:10m rate=10r/s;
      limit_req_zone $binary_remote_addr zone=public_api:10m rate=20r/s;

      map $http_upgrade $connection_upgrade {
        default upgrade;
        ""      close;
      }

      ssl_protocols TLSv1.2 TLSv1.3;
      ssl_session_cache shared:SSL:10m;
      ssl_session_tickets off;

      add_header Strict-Transport-Security "max-age=31536000" always;

      ${lib.concatStringsSep "\n" (lib.mapAttrsToList mkRoute ingress-public.routes)}

      server {
        listen ${listenAddr} ssl default_server;
        server_name _;
        ssl_reject_handshake on;
      }
    }
  '';
in
{
  networking.firewall.allowedTCPPorts = [ 443 ];

  systemd.services.nginx-public = {
    description = "Public nginx reverse proxy";
    wantedBy = [ "multi-user.target" ];
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];

    serviceConfig = {
      Type = "simple";
      ExecStartPre = "${config.services.nginx.package}/bin/nginx -t -c ${configFile}";
      ExecStart = "${config.services.nginx.package}/bin/nginx -c ${configFile}";
      ExecReload = "${pkgs.coreutils}/bin/kill -HUP $MAINPID";
      Restart = "always";
      RestartSec = "5s";

      User = config.services.nginx.user;
      Group = config.services.nginx.group;
      SupplementaryGroups = [ "acme" ];

      RuntimeDirectory = "nginx-public";
      CacheDirectory = "nginx-public";
      LogsDirectory = "nginx-public";

      AmbientCapabilities = [ "CAP_NET_BIND_SERVICE" ];
      CapabilityBoundingSet = [ "CAP_NET_BIND_SERVICE" ];
      NoNewPrivileges = true;
    };
  };
}
