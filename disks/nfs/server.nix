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
            lib.concatMapStringsSep " " (ip: "${ip}(rw,sync,no_subtree_check,crossmnt)") (
              lib.unique (lib.attrValues (lib.filterAttrs (name: _: name != "net-control") config.nether.hosts))
            )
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
