{ config, lib, ... }:
{
  nether = {
    host = {
      name = "nas-control";
      tags = [
        "storage"
        "k8s"
      ];
    };

    users = {
      nas = {
        description = "NAS user";
        hashedPassword = "$y$j9T$IHTThuDFVWNI74Nr4nubk0$kcfgx9VtYd/q4eH9hm2jlMePLMpEOowwkaNvMLJa/zA";
      };
      deploy = {
        description = "Deploy user";
        isDeploy = true;
      };
    };

    zfs = {
      enable = true;
      ui.enable = true;
    };
  };

  networking.hostId = "59bb52aa";

  services.samba = {
    enable = true;
    openFirewall = true;
    settings.global = {
      include = "/etc/samba/shares.d/*.conf";
    };
  };

  services.cockpit.allowed-origins = [
    "https://nas-admin.${config.nether.ingress.domain}"
    "https://${config.nether.network.static-ip}:9090"
    "https://${config.nether.network.service-ip}:9090"
  ];

  systemd.network.networks."10-nether-static" = {
    networkConfig.DHCP = lib.mkForce "no";
    routes = [ { Gateway = "192.168.1.1"; } ];
  };

  imports = [
    ../../disks/disko
    ../../disks/zfs
    ../../disks/nfs
    ../../disks/nfs/server.nix
    ../../disks/iscsi
    ../../k3s
    ../../k3s/node.nix
    ./hardware.nix
  ];
}
