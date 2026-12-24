{ config, pkgs, ... }:
{
  sops.secrets.k3s-token = {
    sopsFile = ../secrets/k3s.yaml;
  };

  services.k3s = {
    enable = true;
    role = "agent";

    package = pkgs.k3s_1_36;

    serverAddr = "https://k3s-control.${config.nether.host.domain}:6443";
    tokenFile = config.sops.secrets.k3s-token.path;
  };
}
