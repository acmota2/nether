{ lib, ... }:
{
  options.nether.zfs = {
    enable = lib.mkEnableOption "ZFS support";

    pool = {
      name = lib.mkOption {
        type = lib.types.str;
        default = "tank";
        description = "Name of the ZFS pool imported at boot";
      };
    };

    arcMaxBytes = lib.mkOption {
      type = lib.types.int;
      default = 8 * 1024 * 1024 * 1024;
      description = "Maximum size of the ZFS ARC cache in bytes. 8 GiB by default";
    };

    autoScrub = {
      enable = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Enable periodic ZFS pool scrubbing";
      };
    };

    ui.enable = lib.mkEnableOption "Cockpit ZFS management UI (cockpit with the cockpit-zfs plugin)";
  };
}
