{ config, ... }: {
  nether = {
    host = {
      name = "services-control";
      is-laptop = true;
      tags = [
        "nas"
        "services"
      ];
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
    ../../disks/disko/non-nvme.nix
    ../../disks/nfs
    ../../observability/beszel
    ../../services/forgejo
    ../../services/infisical
    ../../services/pufferpanel
    ../../virtualization
    ./hardware.nix
  ];
}
