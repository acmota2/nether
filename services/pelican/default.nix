{ config, ... }:
let
  pelicanSecretsFile = ../../secrets/pelican.yaml;
  quadlet = config.virtualisation.quadlet;
  servicesIp = config.nether.hosts.services-control;
  endpoint = config.nether.endpoints."pelican-new";
  listenPort = 80;
  mariadbImage = "docker.io/library/mariadb:11";
  redisImage = "docker.io/library/redis:8-alpine";
  panelImage = "ghcr.io/pelican-dev/panel:latest";
  wingsImage = "ghcr.io/pelican-dev/wings:latest";
in
{
  sops.secrets = {
    pelican_app_key = {
      sopsFile = pelicanSecretsFile;
      format = "yaml";
      key = "app_key";
    };
    pelican_db_password = {
      sopsFile = pelicanSecretsFile;
      format = "yaml";
      key = "db_password";
    };
    pelican_db_root_password = {
      sopsFile = pelicanSecretsFile;
      format = "yaml";
      key = "db_root_password";
    };
  };

  sops.templates."pelican-db.env" = {
    mode = "0400";
    content = ''
      MARIADB_DATABASE=panel
      MARIADB_USER=pelican
      MARIADB_PASSWORD=${config.sops.placeholder.pelican_db_password}
      MARIADB_ROOT_PASSWORD=${config.sops.placeholder.pelican_db_root_password}
    '';
  };

  sops.templates."pelican.env" = {
    mode = "0400";
    content = ''
      APP_URL=${endpoint.url}
      APP_ENV=production
      APP_KEY=${config.sops.placeholder.pelican_app_key}
      APP_TIMEZONE=UTC
      DB_CONNECTION=mariadb
      DB_HOST=pelican-mariadb
      DB_PORT=3306
      DB_DATABASE=panel
      DB_USERNAME=pelican
      DB_PASSWORD=${config.sops.placeholder.pelican_db_password}
      REDIS_HOST=pelican-redis
      REDIS_PORT=6379
      CACHE_STORE=redis
      SESSION_DRIVER=redis
      QUEUE_CONNECTION=redis
    '';
  };

  systemd.tmpfiles.rules = [
    "d /etc/pelican 0755 root root -"
    "d /var/lib/pelican 0755 root root -"
    "d /tmp/pelican 1777 root root -"
  ];

  networking.firewall.allowedTCPPorts = [ endpoint.port ];

  virtualisation.quadlet = {
    networks.pelican-net.networkConfig.internal = false;

    volumes = {
      pelican-data = { };
      pelican-dbdata = { };
      pelican-redis-data = { };
    };

    containers = {
      pelican-mariadb = {
        autoStart = true;
        serviceConfig = {
          Restart = "always";
          RestartSec = "5";
        };
        containerConfig = {
          image = mariadbImage;
          networks = [ quadlet.networks.pelican-net.ref ];
          environmentFiles = [ config.sops.templates."pelican-db.env".path ];
          volumes = [
            "${quadlet.volumes.pelican-dbdata.ref}:/var/lib/mysql"
          ];
          healthCmd = "healthcheck.sh --connect --innodb_initialized";
          healthInterval = "10s";
          healthTimeout = "5s";
          healthRetries = 5;
        };
      };

      pelican-redis = {
        autoStart = true;
        serviceConfig = {
          Restart = "always";
          RestartSec = "5";
        };
        containerConfig = {
          image = redisImage;
          networks = [ quadlet.networks.pelican-net.ref ];
          volumes = [
            "${quadlet.volumes.pelican-redis-data.ref}:/data"
          ];
          healthCmd = "redis-cli ping";
          healthInterval = "10s";
          healthTimeout = "5s";
          healthRetries = 5;
        };
      };

      pelican = {
        autoStart = true;
        unitConfig = {
          After = [
            "pelican-mariadb.service"
            "pelican-redis.service"
          ];
          Requires = [
            "pelican-mariadb.service"
            "pelican-redis.service"
          ];
        };
        serviceConfig = {
          Restart = "always";
          RestartSec = "5";
        };
        containerConfig = {
          image = panelImage;
          networks = [ quadlet.networks.pelican-net.ref ];
          publishPorts = [ "${servicesIp}:${toString endpoint.port}:${toString listenPort}" ];
          environmentFiles = [ config.sops.templates."pelican.env".path ];
          volumes = [
            "${quadlet.volumes.pelican-data.ref}:/var/www/html"
          ];
        };
      };

      pelican-wings = {
        autoStart = true;
        unitConfig = {
          After = [
            "pelican-mariadb.service"
            "pelican-redis.service"
            "pelican.service"
          ];
          Requires = [ "pelican.service" ];
        };
        serviceConfig = {
          Restart = "always";
          RestartSec = "5";
        };
        containerConfig = {
          image = wingsImage;
          networks = [ quadlet.networks.pelican-net.ref ];
          volumes = [
            "/etc/pelican:/etc/pelican"
            "/var/lib/pelican:/var/lib/pelican"
            "/tmp/pelican:/tmp/pelican"
            "/run/podman/podman.sock:/var/run/docker.sock"
          ];
        };
      };
    };
  };
}
