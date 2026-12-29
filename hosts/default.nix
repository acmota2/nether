{
  colmena,
  inputs,
  lib,
  nixpkgs,
  ...
}:

let
  system = "x86_64-linux";
  unstable = inputs.unstable.legacyPackages.${system};
  neovimPkg = inputs.dot-nix-neovim.packages.${system}.default;

  specificModules = {
    k3s-control = ./k3s-control;
    nas-control = ./nas-control;
    net-control = ./net-control;
    services-control = ./services-control;
  };

  commonModules = [
    ./common.nix
    { nether.neovim = neovimPkg; }
  ];

  mkNixos =
    name: _:
    nixpkgs.lib.nixosSystem {
      inherit system;
      specialArgs = {
        inherit inputs unstable;
      };
      modules = commonModules ++ [ specificModules.${name} ];
    };

  mkColmenaNode = name: { config, ... }: {
    imports = [ specificModules.${name} ];
    deployment.targetHost = config.nether.host.address;
  };
in
{
  nixosConfigurations = lib.mapAttrs mkNixos specificModules;

  colmenaHive = colmena.lib.makeHive {
    meta = {
      nixpkgs = import nixpkgs { inherit system; };
      specialArgs = {
        inherit inputs unstable;
      };
    };

    defaults = {
      imports = [ ./common.nix ];
      nether.neovim = neovimPkg;
      deployment = {
        targetUser = "deploy";
        buildOnTarget = true;
        privilegeEscalationCommand = [
          "sudo"
          "-H"
          "--"
        ];
      };
    };

    k3s-control = mkColmenaNode "k3s-control";
    nas-control = mkColmenaNode "nas-control";
    net-control = mkColmenaNode "net-control";
    services-control = mkColmenaNode "services-control";
  };
}
