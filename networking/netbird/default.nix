{
  config,
  lib,
  unstable,
  ...
}:
let
  authDomain = config.nether.endpoints-public.auth.fqdn;
  netbirdDomain = config.nether.endpoints-public.netbird.fqdn;
  netbirdSecretsFile = ../../secrets/netbird.yaml;
  relayPort = config.nether.netbird.relayPort;
  relayCertDir = config.security.acme.certs.${netbirdDomain}.directory;
  relayListenAddr = config.nether.ingress-public.address;
in
{
  options.nether.netbird = {
    relayPort = lib.mkOption {
      type = lib.types.port;
      default = 33080;
      description = "Port for the NetBird relay container and its ingress route.";
    };

    turnMinPort = lib.mkOption {
      type = lib.types.port;
      default = 49160;
      description = "Lowest UDP relay port allocated by coturn.";
    };

    turnMaxPort = lib.mkOption {
      type = lib.types.port;
      default = 49200;
      description = "Highest UDP relay port allocated by coturn.";
    };
  };

  config = {
    sops.secrets = {
      turn_password = {
        format = "yaml";
        key = "turn_password";
        mode = "0400";
        owner = "turnserver";
        sopsFile = netbirdSecretsFile;
      };
      relay_secret = {
        sopsFile = netbirdSecretsFile;
        format = "yaml";
        key = "relay_secret";
      };
      data_store_encryption_key = {
        sopsFile = netbirdSecretsFile;
        format = "yaml";
        key = "data_store_encryption_key";
      };
      relay_env = {
        sopsFile = ../../secrets/relay.env;
        format = "dotenv";
        key = "";
      };
    };

    services.coturn = {
      min-port = config.nether.netbird.turnMinPort;
      max-port = config.nether.netbird.turnMaxPort;
    };

    systemd.services.netbird-management = {
      serviceConfig.RestartSec = "10s";
      unitConfig.StartLimitBurst = 20;
      unitConfig.StartLimitIntervalSec = "5min";
    };

    services.netbird.server = {
      enable = true;
      enableNginx = false;
      domain = netbirdDomain;
      dashboard.package = unstable.netbird-dashboard;
      management.package = unstable.netbird-management;
      signal.package = unstable.netbird-signal;

      dashboard.settings = {
        AUTH_AUTHORITY = "https://${authDomain}/application/o/netbird/";
        AUTH_CLIENT_ID = "netbird";
        AUTH_AUDIENCE = "netbird";
        AUTH_REDIRECT_URI = "/#callback";
        AUTH_SILENT_REDIRECT_URI = "/#silent-callback";
        AUTH_SUPPORTED_SCOPES = "openid profile email offline_access api";
        USE_AUTH0 = "false";
      };

      coturn = {
        enable = true;
        domain = netbirdDomain;
        openPorts = [ 3478 ];
        passwordFile = config.sops.secrets.turn_password.path;
      };

      management = {
        oidcConfigEndpoint = "https://${authDomain}/application/o/netbird/.well-known/openid-configuration";
        settings = {
          ReverseProxy = {
            TrustedHTTPProxies = [ "127.0.0.1/32" ];
            TrustedPeers = [ "127.0.0.1/32" ];
          };
          DataStoreEncryptionKey._secret = config.sops.secrets.data_store_encryption_key.path;
          TURNConfig = {
            Secret._secret = config.sops.secrets.turn_password.path;
            Turns = [
              {
                Proto = "udp";
                URI = "turn:${netbirdDomain}:3478";
                Username = "netbird";
                Password._secret = config.sops.secrets.turn_password.path;
              }
            ];
          };
          Relay = {
            Addresses = [
              "rels://${netbirdDomain}:443"
              "rels://${netbirdDomain}:${toString relayPort}"
            ];
            CredentialsTTL = "24h";
            Secret._secret = config.sops.secrets.relay_secret.path;
          };
        };
      };
    };

    # Direct relay access on relayPort (TCP WebSocket + UDP QUIC, TLS terminated
    # by the relay with the ACME cert) so clients can race QUIC against the
    # ws-through-nginx path on 443 instead of relying on TCP alone.
    networking.firewall = {
      allowedTCPPorts = [ relayPort ];
      allowedUDPPorts = [ relayPort ];
    };

    virtualisation.oci-containers.containers.netbird-relay = {
      image = "docker.io/netbirdio/relay:0.85.2";
      ports = [
        "127.0.0.1:${toString relayPort}:${toString relayPort}"
        "${relayListenAddr}:${toString relayPort}:${toString relayPort}/tcp"
        "${relayListenAddr}:${toString relayPort}:${toString relayPort}/udp"
      ];
      volumes = [ "${relayCertDir}:/certs:ro" ];
      environment = {
        NB_LOG_LEVEL = "info";
        NB_LISTEN_ADDRESS = ":${toString relayPort}";
        NB_EXPOSED_ADDRESS = "rels://${netbirdDomain}:${toString relayPort}";
        NB_TLS_CERT_FILE = "/certs/fullchain.pem";
        NB_TLS_KEY_FILE = "/certs/key.pem";
      };
      environmentFiles = [ config.sops.secrets.relay_env.path ];
    };
  };
}
