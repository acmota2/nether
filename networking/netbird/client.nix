{
  config,
  lib,
  unstable,
  ...
}:
{
  options.nether.netbird.client.isLocalRoutingPeer =
    lib.mkEnableOption "Enable if is routing peer for local netowrk";

  config = {
    sops.secrets.setup_key = {
      sopsFile = ../../secrets/netbird.yaml;
      format = "yaml";
      key = "setup_key";
    };
    services.netbird.package = unstable.netbird;

    services.netbird.clients.wt0 = {
      login = {
        enable = true;
        setupKeyFile = config.sops.secrets.setup_key.path;
      };

      port = 51821;
      ui.enable = false;

      openFirewall = true;
      openInternalFirewall = true;

      config.ManagementUrl = {
        Scheme = "https";
        Host = "netbird.voldemota.xyz:443";
      };
    };

    boot.kernel.sysctl."net.ipv4.ip_forward" = 1;
  };
}
