{ config, lib, ... }:
let
  hasPodmanSocket =
    (config.virtualisation.podman.enable or false)
    && (config.virtualisation.podman.dockerSocket.enable or false);
in
{
  services.beszel.agent = {
    enable = true;
    environment = {
      HUB_URL = config.nether.endpoints.beszel.url;
      # Placeholder values: replace with the key and token shown in the Beszel hub UI.
      KEY = "ssh-ed25519 AAAA...";
      TOKEN = "your-token";
    } // lib.optionalAttrs hasPodmanSocket {
      DOCKER_HOST = "unix:///run/podman/podman.sock";
    };
  };
}
