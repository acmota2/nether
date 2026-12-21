{ config, lib, ... }:
{
  config = lib.mkIf config.nether.host.is-laptop {
    powerManagement.enable = false;

    services = {
      logind.settings.Login = {
        HandleLidSwitch = "ignore";
        HandleLidSwitchExternalPower = "ignore";
        HandleLidSwitchDocked = "ignore";
        HandleSuspendKey = "ignore";
        HandleHibernateKey = "ignore";
      };

      tlp.enable = false;
      power-profiles-daemon.enable = false;
      auto-cpufreq.enable = false;
    };

    systemd.sleep.settings.Sleep = {
      AllowSuspend = "no";
      AllowHibernation = "no";
      AllowHybridSleep = "no";
      AllowSuspendThenHibernate = "no";
    };
  };
}
