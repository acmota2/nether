{ config, ... }:
let
  authPort = config.nether.endpoints-public.auth.port;
  authentikVersion = "2026.11.1";
  postgresImage = "docker.io/library/postgres:19-alpine";
  authentikSecretsFile = ../../secrets/authentik.yaml;
  quadlet = config.virtualisation.quadlet;
in
{
  sops.secrets = {
    secret_key = {
      sopsFile = authentikSecretsFile;
      format = "yaml";
      key = "secret_key";
    };
    pg_password = {
      sopsFile = authentikSecretsFile;
      format = "yaml";
      key = "pg_password";
    };
  };

  sops.templates."authentik-pg.env" = {
    mode = "0400";
    content = ''
      POSTGRES_DB=authentik
      POSTGRES_USER=authentik
      POSTGRES_PASSWORD=${config.sops.placeholder.pg_password}
    '';
  };

  sops.templates."authentik.env" = {
    mode = "0400";
    content = ''
      AUTHENTIK_SECRET_KEY=${config.sops.placeholder.secret_key}
      AUTHENTIK_POSTGRESQL__HOST=authentik-postgres
      AUTHENTIK_POSTGRESQL__PORT=5432
      AUTHENTIK_POSTGRESQL__NAME=authentik
      AUTHENTIK_POSTGRESQL__USER=authentik
      AUTHENTIK_POSTGRESQL__PASSWORD=${config.sops.placeholder.pg_password}
    '';
  };

  virtualisation.quadlet = {
    networks.authentik-net.networkConfig.internal = false;

    volumes = {
      authentik-pgdata = { };
      authentik-media = { };
      authentik-templates = { };
    };

    containers = {
      authentik-postgres = {
        autoStart = true;
        serviceConfig = {
          Restart = "always";
          RestartSec = "5";
        };
        containerConfig = {
          image = postgresImage;
          networks = [ quadlet.networks.authentik-net.ref ];
          environments = {
            PGDATA = "/var/lib/postgresql/data/pgdata";
          };
          environmentFiles = [ config.sops.templates."authentik-pg.env".path ];
          volumes = [
            "${quadlet.volumes.authentik-pgdata.ref}:/var/lib/postgresql/data"
          ];
          healthCmd = "pg_isready -U authentik -d authentik";
          healthInterval = "10s";
          healthTimeout = "5s";
          healthRetries = 5;
        };
      };

      authentik-server = {
        autoStart = true;
        unitConfig = {
          After = [ "authentik-postgres.service" ];
          Requires = [ "authentik-postgres.service" ];
        };
        serviceConfig = {
          Restart = "always";
          RestartSec = "5";
        };
        containerConfig = {
          image = "ghcr.io/goauthentik/server:${authentikVersion}";
          exec = "server";
          networks = [ quadlet.networks.authentik-net.ref ];
          publishPorts = [ "127.0.0.1:${toString authPort}:9000" ];
          environments = {
            AUTHENTIK_DISABLE_STARTUP_ANALYTICS = "true";
          };
          environmentFiles = [ config.sops.templates."authentik.env".path ];
          volumes = [
            "${quadlet.volumes.authentik-media.ref}:/media"
            "${quadlet.volumes.authentik-templates.ref}:/templates"
          ];
        };
      };

      authentik-worker = {
        autoStart = true;
        unitConfig = {
          After = [
            "authentik-postgres.service"
            "authentik-server.service"
          ];
          Requires = [ "authentik-postgres.service" ];
        };
        serviceConfig = {
          Restart = "always";
          RestartSec = "5";
        };
        containerConfig = {
          image = "ghcr.io/goauthentik/server:${authentikVersion}";
          exec = "worker";
          networks = [ quadlet.networks.authentik-net.ref ];
          environments = {
            AUTHENTIK_DISABLE_STARTUP_ANALYTICS = "true";
          };
          environmentFiles = [ config.sops.templates."authentik.env".path ];
          volumes = [
            "${quadlet.volumes.authentik-media.ref}:/media"
            "${quadlet.volumes.authentik-templates.ref}:/templates"
          ];
        };
      };
    };
  };
}
