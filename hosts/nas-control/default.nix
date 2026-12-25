{ config, ... }:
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

    # Pool "tank" (3x 12TB, RAID-Z1) is created imperatively via the
    # Cockpit ZFS UI once the disks are connected; datasets/folders
    # under /tank stay out of the repo. ARC capped at 8 GiB (default).
    zfs = {
      enable = true;
      ui.enable = true;
    };
  };

  # Required by ZFS; regenerate per-machine if this host is ever rebuilt
  # elsewhere: head -c 4 /dev/urandom | od -t x4
  networking.hostId = "59bb52aa";

  services.cockpit.allowed-origins = [
    "https://nas-admin.${config.nether.ingress.domain}"
    "https://${config.nether.network.static-ip}:9090"
    "https://${config.nether.network.service-ip}:9090"
  ];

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
