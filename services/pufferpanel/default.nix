{ config, ... }:
let
  pufferpanelSecretsFile = ../../secrets/pufferpanel.yaml;
  quadlet = config.virtualisation.quadlet;
  serviceIp = config.nether.network.service-ip;
  endpoint = config.nether.endpoints.pufferpanel;
  listenPort = 8080;
  sftpPort = 5657;
  pufferpanelImage = "docker.io/pufferpanel/pufferpanel:3.0.9";
in
{
  assertions = [
    {
      assertion = serviceIp != null;
      message = "PufferPanel requires nether.network.service-ip to be configured";
    }
  ];

  sops.secrets = {
    pufferpanel_session_key = {
      sopsFile = pufferpanelSecretsFile;
      format = "yaml";
      key = "session_key";
    };
    pufferpanel_token = {
      sopsFile = pufferpanelSecretsFile;
      format = "yaml";
      key = "token";
    };
  };

  sops.templates."pufferpanel.env" = {
    mode = "0400";
    content = ''
      PUFFER_WEB_HOST=0.0.0.0:${toString listenPort}
      PUFFER_PANEL_SETTINGS_MASTERURL=${endpoint.url}
      PUFFER_PANEL_SESSIONKEY=${config.sops.placeholder.pufferpanel_session_key}
      PUFFER_PANEL_TOKEN=${config.sops.placeholder.pufferpanel_token}
      PUFFER_PANEL_WEB_COOKIES_SECURE=true
      PUFFER_SECURITY_TRUSTEDPROXIES=${config.nether.ingress.address}
      PUFFER_DOCKER_ROOT=/var/lib/pufferpanel
    '';
  };

  systemd.tmpfiles.rules = [
    "d /var/lib/pufferpanel 0755 root root -"
    "d /var/log/pufferpanel 0755 root root -"
  ];

  networking.firewall = {
    allowedTCPPorts = [
      endpoint.port
      sftpPort
      25565
    ];
    allowedUDPPorts = [ 25565 ];
  };

  virtualisation.quadlet = {
    networks.pufferpanel-net.networkConfig.internal = false;

    containers.pufferpanel = {
      autoStart = true;
      serviceConfig = {
        Restart = "always";
        RestartSec = "5";
      };
      containerConfig = {
        image = pufferpanelImage;
        networks = [ quadlet.networks.pufferpanel-net.ref ];
        publishPorts = [
          "${serviceIp}:${toString endpoint.port}:${toString listenPort}"
          "${serviceIp}:${toString sftpPort}:${toString sftpPort}"
          # Game server ports are published by PufferPanel on the sibling
          # containers it creates via the docker socket, not here.
        ];
        environmentFiles = [ config.sops.templates."pufferpanel.env".path ];
        volumes = [
          "/var/lib/pufferpanel:/var/lib/pufferpanel"
          "/var/log/pufferpanel:/var/log/pufferpanel"
          "/run/podman/podman.sock:/var/run/docker.sock"
        ];
      };
    };
  };
}
