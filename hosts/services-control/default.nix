{ config, ... }: {
  nether = {
    host = {
      name = "services-control";
      is-laptop = true;
      tags = [ "services" ];
    };
    users = {
      services = {
        description = "Services user";
      };
      deploy = {
        description = "Deploy user";
        isDeploy = true;
      };
    };
  };

  services.openssh.listenAddresses = [
    {
      addr = config.nether.network.static-ip;
      port = 22;
    }
  ];

  imports = [
    ../../disks/disko
    ../../services/forgejo
    ../../services/infisical
    ../../services/pelican
    ../../virtualization
    ./hardware.nix
  ];
}
