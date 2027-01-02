{ config, lib, ... }:
{
  options.nether.nfs.server = {
    exportPath = lib.mkOption {
      type = lib.types.str;
      default = "/tank";
      description = "Directory exported over NFS (the ZFS pool root mountpoint). Datasets/folders created under it are shared without repo changes.";
    };
  };

  config = {
    services.nfs = {
      server = {
        enable = true;
        exports = lib.concatStringsSep "\n" [
          "${config.nether.nfs.server.exportPath} ${
            lib.concatMapStringsSep " " (net: "${net}(rw,sync,no_subtree_check,crossmnt)") [
              "192.168.1.0/24"
              "100.111.0.0/16"
            ]
          }"
        ];
      };
    };

    networking.firewall = {
      allowedTCPPorts = [
        111
        2049
      ];
      allowedUDPPorts = [ 111 ];
    };
  };
}
