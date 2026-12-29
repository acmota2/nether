{ config, ... }:
let
  forgejoSecretsFile = ../../secrets/forgejo.yaml;
  quadlet = config.virtualisation.quadlet;
  servicesIp = config.nether.network.static-ip;
  serviceIp = config.nether.network.service-ip;
  endpoint = config.nether.endpoints.git;
  httpPort = endpoint.port;
  sshDomain = "git.nether.${config.nether.domain}";
  sshPort = 22;
  sshListenPort = 2222; # Forgejo user can't bind to 22
  postgresImage = "docker.io/library/postgres:19-alpine";
  forgejoImage = "codeberg.org/forgejo/forgejo:15";
in
{
  assertions = [
    {
      assertion = serviceIp != null;
      message = "Forgejo SSH requires nether.network.service-ip to be configured";
    }
  ];

  sops.secrets = {
    forgejo_db_password = {
      sopsFile = forgejoSecretsFile;
      format = "yaml";
      key = "db_password";
    };
    forgejo_secret_key = {
      sopsFile = forgejoSecretsFile;
      format = "yaml";
      key = "secret_key";
    };
  };

  sops.templates."forgejo-pg.env" = {
    mode = "0400";
    content = ''
      POSTGRES_DB=forgejo
      POSTGRES_USER=forgejo
      POSTGRES_PASSWORD=${config.sops.placeholder.forgejo_db_password}
    '';
  };

  sops.templates."forgejo.env" = {
    mode = "0400";
    content = ''
      FORGEJO__database__DB_TYPE=postgres
      FORGEJO__database__HOST=forgejo-postgres:5432
      FORGEJO__database__NAME=forgejo
      FORGEJO__database__USER=forgejo
      FORGEJO__database__PASSWD=${config.sops.placeholder.forgejo_db_password}
      FORGEJO__security__SECRET_KEY=${config.sops.placeholder.forgejo_secret_key}
      FORGEJO__server__ROOT_URL=${endpoint.url}/
      FORGEJO__server__DOMAIN=${endpoint.fqdn}
      FORGEJO__server__HTTP_PORT=${toString httpPort}
      FORGEJO__server__SSH_DOMAIN=${sshDomain}
      FORGEJO__server__SSH_PORT=${toString sshPort}
      FORGEJO__server__START_SSH_SERVER=true
      FORGEJO__server__SSH_LISTEN_PORT=${toString sshListenPort}
      FORGEJO__service__NO_REPLY_ADDRESS=noreply.${endpoint.fqdn}
    '';
  };

  networking.firewall.allowedTCPPorts = [
    sshPort
    httpPort
  ];

  virtualisation.quadlet = {
    networks.forgejo-net.networkConfig.internal = false;

    volumes = {
      forgejo-data = { };
      forgejo-pgdata = { };
    };

    containers = {
      forgejo-postgres = {
        autoStart = true;
        serviceConfig = {
          Restart = "always";
          RestartSec = "5";
        };
        containerConfig = {
          image = postgresImage;
          networks = [ quadlet.networks.forgejo-net.ref ];
          environments = {
            PGDATA = "/var/lib/postgresql/data/pgdata";
          };
          environmentFiles = [ config.sops.templates."forgejo-pg.env".path ];
          volumes = [
            "${quadlet.volumes.forgejo-pgdata.ref}:/var/lib/postgresql/data"
          ];
          healthCmd = "pg_isready -U forgejo -d forgejo";
          healthInterval = "10s";
          healthTimeout = "5s";
          healthRetries = 5;
        };
      };

      forgejo = {
        autoStart = true;
        unitConfig = {
          After = [ "forgejo-postgres.service" ];
          Requires = [ "forgejo-postgres.service" ];
        };
        serviceConfig = {
          Restart = "always";
          RestartSec = "5";
        };
        containerConfig = {
          image = forgejoImage;
          networks = [ quadlet.networks.forgejo-net.ref ];
          publishPorts = [
            "${servicesIp}:${toString httpPort}:${toString httpPort}"
            "${serviceIp}:${toString sshPort}:${toString sshListenPort}"
          ];
          environmentFiles = [ config.sops.templates."forgejo.env".path ];
          volumes = [
            "${quadlet.volumes.forgejo-data.ref}:/data"
          ];
        };
      };
    };
  };
}
