{ inputs, ... }:
{
  imports = [ inputs.disko.nixosModules.disko ];

  disko.devices = {
    disk = {
      main = {
        type = "disk";
        device = "/dev/nvme0n1"; # Replace with /dev/disk/by-id/... if you have multiple NVMe drives
        content = {
          type = "gpt";
          partitions = {
            ESP = {
              type = "EF00";
              size = "1G"; # Larger than 500M to avoid filling up with multiple NixOS generations/kernels
              content = {
                type = "filesystem";
                format = "vfat";
                mountpoint = "/boot";
                mountOptions = [
                  "fmask=0077"
                  "dmask=0077"
                ];
              };
            };
            root = {
              size = "100%";
              content = {
                type = "filesystem";
                format = "ext4";
                mountpoint = "/";
              };
            };
          };
        };
      };
    };
  };
}
