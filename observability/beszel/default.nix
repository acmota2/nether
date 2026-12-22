{ config, lib, ... }:
let
  hasPodmanSocket =
    (config.virtualisation.podman.enable or false)
    && (config.virtualisation.podman.dockerSocket.enable or false);
  beszelSecretsFile = ../../secrets/beszel.yaml;
in
{
  sops.secrets.beszel_agent_token = {
    sopsFile = beszelSecretsFile;
    format = "yaml";
    key = "token";
  };

  sops.templates."beszel-agent.env" = {
    mode = "0400";
    content = ''
      KEY=ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIE24SPL0qfe36nKnv8bFrhDAaP7e26MERBh0r2dgzwRz
      TOKEN=${config.sops.placeholder.beszel_agent_token}
    '';
  };

  services.beszel.agent = {
    enable = true;
    environment = {
      HUB_URL = config.nether.endpoints.beszel.url;
      SYSTEM_NAME = config.nether.host.name;
    } // lib.optionalAttrs hasPodmanSocket {
      DOCKER_HOST = "unix:///run/podman/podman.sock";
    };
    environmentFile = config.sops.templates."beszel-agent.env".path;
  };
}
