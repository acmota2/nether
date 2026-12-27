{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.nether.zfs;
in
{
  imports = [ ./options.nix ];

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = config.networking.hostId != "";
        message = "nether.zfs requires networking.hostId to be set (generate with: head -c 4 /dev/urandom | od -t x4).";
      }
    ];

    boot = {
      supportedFilesystems = [ "zfs" ];
      zfs.extraPools = [ cfg.pool.name ];
      kernelParams = [ "zfs.zfs_arc_max=${toString cfg.arcMaxBytes}" ];
    };

    services.zfs.autoScrub.enable = cfg.autoScrub.enable;

    environment.systemPackages = with pkgs; [
      zfs
      smartmontools
    ];

    services.cockpit = lib.mkIf cfg.ui.enable {
      enable = true;
      plugins = with pkgs; [
        cockpit-zfs
        cockpit-files
      ];
      openFirewall = true;
    };
  };
}
