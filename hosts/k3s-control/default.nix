{ config, lib, ... }:
{
  nether = {
    host = {
      name = "k3s-control";
      tags = [
        "services"
        "k8s"
        "nas"
      ];
    };
    users = {
      k8s = {
        description = "Kubernetes user";
      };
      deploy = {
        description = "Deploy user";
        isDeploy = true;
      };
    };
  };

  imports = [
    ../../disks/disko
    ../../disks/iscsi
    ../../disks/nfs
    ../../k3s/control-plane.nix
    ../../k3s
    ./hardware.nix
  ];
}
