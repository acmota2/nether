{ config, lib, ... }:
let
  inherit (config.nether) ingress;

  mkRoute =
    route:
    let
      scheme = if route.tls then "https" else "http";
      proxyLocations = lib.optionalAttrs (route.host != null) {
        "/" = {
          proxyPass = "${scheme}://${route.host}:${toString route.port}";
          proxyWebsockets = route.websockets or true;
        }
        // lib.optionalAttrs ((route.tls or false) && !(route.tlsVerify or true)) {
          extraConfig = "proxy_ssl_verify off;";
        };
      };
    in
    {
      forceSSL = true;
      useACMEHost = ingress.domain;
      locations = proxyLocations // (route.extraLocations or { });
    }
    // lib.optionalAttrs (route.root != null) {
      inherit (route) root;
    }
    // lib.optionalAttrs (route.extraConfig != "") {
      inherit (route) extraConfig;
    };
in
{
  assertions = lib.mapAttrsToList (name: route: {
    assertion = route.host == null || route.port != null;
    message = "nether.ingress.routes.${name}: `port` is required when `host` is set.";
  }) ingress.routes;

  networking.firewall = {
    enable = true;
    allowedTCPPorts = [
      80
      443
    ];
  };

  services.nginx = {
    enable = true;
    recommendedTlsSettings = true;
    recommendedProxySettings = true;
    defaultListenAddresses = [ ingress.address ];

    virtualHosts =
      lib.mapAttrs' (
        name: route: lib.nameValuePair "${name}.${ingress.domain}" (mkRoute route)
      ) ingress.routes
      // {
        "_" = {
          default = true;
          rejectSSL = true;
          locations."/" = {
            return = "444";
          };
        };
      };
  };
}
