{ config, lib, ... }:
let
  routeType = lib.types.submodule {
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
  };

  endpointType = lib.types.submodule {
    options = {
      fqdn = lib.mkOption {
        type = lib.types.str;
        description = "Public fully-qualified domain name of the endpoint.";
      };

      url = lib.mkOption {
        type = lib.types.str;
        description = "Public HTTPS URL of the endpoint.";
      };

      host = lib.mkOption {
        type = lib.types.nullOr lib.types.str;
        default = null;
        description = "Backend host or address for the endpoint.";
      };

      port = lib.mkOption {
        type = lib.types.nullOr lib.types.port;
        default = null;
        description = "Backend port for the endpoint.";
      };
    };
  };

  mkEndpoints =
    ingress: routes:
    lib.mapAttrs (name: route: {
      fqdn = "${name}.${ingress.domain}";
      url = "https://${name}.${ingress.domain}";
      inherit (route) host port;
    }) routes;
in
{
  options.nether = {
    ingress = {
      domain = lib.mkOption {
        type = lib.types.str;
        default = "home.${config.nether.domain}";
        description = "Domain under which ingress routes are published.";
      };

      address = lib.mkOption {
        type = lib.types.str;
        default = config.nether.hosts.net-control;
        description = "Address the ingress wildcard DNS record points at.";
      };

      routes = lib.mkOption {
        type = lib.types.attrsOf routeType;
        default = { };
        description = "Routes published as <name>.<domain>.";
      };
    };

    ingress-public = {
      domain = lib.mkOption {
        type = lib.types.str;
        default = config.nether.domain;
        description = "Domain under which public ingress routes are published.";
      };

      address = lib.mkOption {
        type = lib.types.str;
        default = config.nether.service-hosts.net-control;
        description = "Address the public ingress listens on and public DNS records point at.";
      };

      routes = lib.mkOption {
        type = lib.types.attrsOf routeType;
        default = { };
        description = "Public routes published as <name>.<domain>.";
      };

      testPort = lib.mkOption {
        type = lib.types.nullOr lib.types.port;
        default = 8443;
        description = "Optional loopback port for local testing of public vhosts.";
      };
    };

    endpoints = lib.mkOption {
      type = lib.types.attrsOf endpointType;
      description = "Derived endpoints for proxied ingress routes.";
    };

    endpoints-public = lib.mkOption {
      type = lib.types.attrsOf endpointType;
      description = "Derived endpoints for public ingress routes.";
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

  config.nether.endpoints = mkEndpoints config.nether.ingress (
    lib.filterAttrs (_: route: route.host != null && route.port != null) config.nether.ingress.routes
  );
  config.nether.endpoints-public = mkEndpoints config.nether.ingress-public config.nether.ingress-public.routes;
}
