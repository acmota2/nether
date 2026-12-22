_: {
  nether = {
    host = {
      name = "compute-control";
      tags = [ "services" ];
    };
    users = {
      compute = {
        description = "Compute user";
      };
      deploy = {
        description = "Deploy user";
        isDeploy = true;
      };
    };
  };

  imports = [
    ../../disks/disko/nas-control.nix
    ../../disks/nfs
    ./hardware.nix
  ];
}
