{ config, ... }:
let
  rustfsSecretsFile = ../../secrets/rustfs.yaml;
  serviceIp = config.nether.network.service-ip;
  s3Port = 9000;
  consolePort = 9001;
  storageDir = "/tank/s3";
  rustfsImage = "docker.io/rustfs/rustfs:1.1.0";
in
{
  assertions = [
    {
      assertion = serviceIp != null;
      message = "RustFS requires nether.network.service-ip to be configured";
    }
  ];

  sops.secrets = {
    rustfs_access_key = {
      sopsFile = rustfsSecretsFile;
      format = "yaml";
      key = "access_key";
    };
    rustfs_secret_key = {
      sopsFile = rustfsSecretsFile;
      format = "yaml";
      key = "secret_key";
    };
  };

  sops.templates."rustfs.env" = {
    mode = "0400";
    content = ''
      RUSTFS_ACCESS_KEY=${config.sops.placeholder.rustfs_access_key}
      RUSTFS_SECRET_KEY=${config.sops.placeholder.rustfs_secret_key}
      RUSTFS_ADDRESS=:${toString s3Port}
      RUSTFS_CONSOLE_ADDRESS=:${toString consolePort}
      RUSTFS_CONSOLE_ENABLE=true
      RUSTFS_WEBSITE_DOMAINS=web.${config.nether.ingress.domain}
      RUSTFS_VOLUMES=/data
    '';
  };

  # RustFS runs as UID/GID 10001 in its image and needs write access to the
  # (already existing) /tank/s3 dataset.
  systemd.tmpfiles.rules = [
    "d ${storageDir} 0755 10001 10001 -"
  ];

  networking.firewall.allowedTCPPorts = [
    s3Port
    consolePort
  ];

  virtualisation.quadlet.containers.rustfs = {
    autoStart = true;
    serviceConfig = {
      Restart = "always";
      RestartSec = "5";
    };
    containerConfig = {
      image = rustfsImage;
      publishPorts = [
        "${serviceIp}:${toString s3Port}:${toString s3Port}"
        "${serviceIp}:${toString consolePort}:${toString consolePort}"
      ];
      environmentFiles = [ config.sops.templates."rustfs.env".path ];
      volumes = [
        "${storageDir}:/data"
      ];
    };
  };
}
