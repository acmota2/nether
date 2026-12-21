{ config, ... }: {
  services.beszel.hub = {
    enable = true;
    port = config.nether.endpoints.beszel.port;
  };
}
