{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (config.nether) ingress;
  public = config.nether.ingress-public;
  endpointsPublic = config.nether.endpoints-public;
  email = "acmota2@gmail.com";
in
{
  sops.secrets.cloudflare-token = {
    sopsFile = ../../secrets/cloudflare.env;
    format = "dotenv";
    key = "";
  };

  security.acme = {
    acceptTerms = true;
    defaults = {
      inherit email;
      server = "https://acme-v02.api.letsencrypt.org/directory";
    };
    certs = {
      ${ingress.domain} = {
        dnsAuthoritativePropagationCheck = true;
        dnsProvider = "cloudflare";
        dnsResolver = "1.1.1.1:53";
        domain = ingress.domain;
        environmentFile = config.sops.secrets.cloudflare-token.path;
        extraDomainNames = [
          "*.${ingress.domain}"
          "*.web.${ingress.domain}"
        ];
        group = config.nether.acme.group;
        reloadServices = config.nether.acme.reloadServices;
      };
    }
    // lib.mapAttrs' (
      name: _:
      let
        fqdn = endpointsPublic.${name}.fqdn;
      in
      lib.nameValuePair fqdn {
        dnsAuthoritativePropagationCheck = true;
        dnsProvider = "cloudflare";
        dnsResolver = "1.1.1.1:53";
        domain = fqdn;
        environmentFile = config.sops.secrets.cloudflare-token.path;
        group = config.nether.acme.group;
        reloadServices = [ "nginx-public" ];
        # NetBird relay reads the cert only at startup; restart it on renewal.
        postRun = lib.optionalString (name == "netbird") ''
          ${pkgs.systemd}/bin/systemctl restart podman-netbird-relay.service || true
        '';
      }
    ) public.routes;
  };
}
