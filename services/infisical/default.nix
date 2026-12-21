{ config, ... }:
let
  infisicalSecretsFile = ../../secrets/infisical.yaml;
  quadlet = config.virtualisation.quadlet;
  servicesIp = config.nether.hosts.services-control;
  endpoint = config.nether.endpoints."infisical-new";
  listenPort = 8080;
  postgresImage = "docker.io/library/postgres:19-alpine";
  redisImage = "docker.io/library/redis:8-alpine";
  infisicalImage = "docker.io/infisical/infisical:latest-postgres";
in
{
  sops.secrets = {
    infisical_db_password = {
      sopsFile = infisicalSecretsFile;
      format = "yaml";
      key = "db_password";
    };
    infisical_encryption_key = {
      sopsFile = infisicalSecretsFile;
      format = "yaml";
      key = "encryption_key";
    };
    infisical_auth_secret = {
      sopsFile = infisicalSecretsFile;
      format = "yaml";
      key = "auth_secret";
    };
  };

  sops.templates."infisical-pg.env" = {
    mode = "0400";
    content = ''
      POSTGRES_DB=infisical
      POSTGRES_USER=infisical
      POSTGRES_PASSWORD=${config.sops.placeholder.infisical_db_password}
    '';
  };

  sops.templates."infisical.env" = {
    mode = "0400";
    content = ''
      SITE_URL=${endpoint.url}
      DB_CONNECTION_URI=postgresql://infisical:${config.sops.placeholder.infisical_db_password}@infisical-postgres:5432/infisical
      REDIS_URL=redis://infisical-redis:6379
      ENCRYPTION_KEY=${config.sops.placeholder.infisical_encryption_key}
      AUTH_SECRET=${config.sops.placeholder.infisical_auth_secret}
      TELEMETRY_ENABLED=false
    '';
  };

  networking.firewall.allowedTCPPorts = [ endpoint.port ];

  virtualisation.quadlet = {
    networks.infisical-net.networkConfig.internal = false;

    volumes = {
      infisical-pgdata = { };
      infisical-redis-data = { };
    };

    containers = {
      infisical-postgres = {
        autoStart = true;
        serviceConfig = {
          Restart = "always";
          RestartSec = "5";
        };
        containerConfig = {
          image = postgresImage;
          networks = [ quadlet.networks.infisical-net.ref ];
          environments = {
            PGDATA = "/var/lib/postgresql/data/pgdata";
          };
          environmentFiles = [ config.sops.templates."infisical-pg.env".path ];
          volumes = [
            "${quadlet.volumes.infisical-pgdata.ref}:/var/lib/postgresql/data"
          ];
          healthCmd = "pg_isready -U infisical -d infisical";
          healthInterval = "10s";
          healthTimeout = "5s";
          healthRetries = 5;
        };
      };

      infisical-redis = {
        autoStart = true;
        serviceConfig = {
          Restart = "always";
          RestartSec = "5";
        };
        containerConfig = {
          image = redisImage;
          networks = [ quadlet.networks.infisical-net.ref ];
          volumes = [
            "${quadlet.volumes.infisical-redis-data.ref}:/data"
          ];
          healthCmd = "redis-cli ping";
          healthInterval = "10s";
          healthTimeout = "5s";
          healthRetries = 5;
        };
      };

      infisical = {
        autoStart = true;
        unitConfig = {
          After = [
            "infisical-postgres.service"
            "infisical-redis.service"
          ];
          Requires = [
            "infisical-postgres.service"
            "infisical-redis.service"
          ];
        };
        serviceConfig = {
          Restart = "always";
          RestartSec = "5";
        };
        containerConfig = {
          image = infisicalImage;
          networks = [ quadlet.networks.infisical-net.ref ];
          publishPorts = [ "${servicesIp}:${toString endpoint.port}:${toString listenPort}" ];
          environmentFiles = [ config.sops.templates."infisical.env".path ];
        };
      };
    };
  };
}
