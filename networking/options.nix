{ lib, ... }:
{
  options.nether = {
    ingress = {
      domain = lib.mkOption {
        type = lib.types.str;
        default = "home.voldemota.xyz";
        description = "Domain under which ingress routes are published.";
      };

      address = lib.mkOption {
        type = lib.types.str;
        default = "192.168.1.220";
        description = "Address the ingress wildcard DNS record points at.";
      };

      routes = lib.mkOption {
        type = lib.types.attrsOf (
          lib.types.submodule {
            options = {
              extraLocations = lib.mkOption {
                type = lib.types.attrsOf lib.types.anything;
                default = { };
                description = "Additional nginx location blocks for this route.";
              };

              extraConfig = lib.mkOption {
                type = lib.types.str;
                default = "";
                description = "Extra vhost-level nginx configuration for this route.";
              };

              host = lib.mkOption {
                type = lib.types.nullOr lib.types.str;
                default = null;
                description = "Backend host or address. Null for routes that are not reverse-proxied.";
              };

              port = lib.mkOption {
                type = lib.types.nullOr lib.types.port;
                default = null;
                description = "Backend port. Required when host is set.";
              };

              root = lib.mkOption {
                type = lib.types.nullOr lib.types.path;
                default = null;
                description = "Serve static files from this root instead of reverse-proxying.";
              };

              tls = lib.mkOption {
                type = lib.types.bool;
                default = false;
                description = "Connect to the backend over HTTPS.";
              };

              tlsVerify = lib.mkOption {
                type = lib.types.bool;
                default = true;
                description = "Verify the backend TLS certificate.";
              };

              websockets = lib.mkOption {
                type = lib.types.bool;
                default = true;
                description = "Proxy WebSocket upgrades.";
              };
            };
          }
        );
        default = { };
        description = "Routes published as <name>.<domain>.";
      };
    };

    acme = {
      group = lib.mkOption {
        type = lib.types.str;
        default = "nginx";
        description = "Group that can read issued certificates.";
      };

      reloadServices = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ "nginx" ];
        description = "Services restarted after certificate renewal.";
      };
    };
  };
}
