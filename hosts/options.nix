{ config, lib, ... }:

let
  inventory = import ./inventory.nix;
  hostNetwork = inventory.${config.nether.host.name} or { };
in

{
  options = {
    nether = {
      network = {
        static-ip = lib.mkOption {
          type = lib.types.str;
          default =
            hostNetwork.static-ip
              or (throw "nether.network.static-ip is required for ${config.nether.host.name}");
          description = "Primary/internal IPv4 address for this machine";
        };

        service-ip = lib.mkOption {
          type = lib.types.nullOr lib.types.str;
          default = hostNetwork.service-ip or null;
          description = "Optional secondary IPv4 address used for published services";
        };

        prefix-length = lib.mkOption {
          type = lib.types.ints.between 0 32;
          default = 24;
          description = "IPv4 prefix length used when assigning static addresses";
        };

        gateway = lib.mkOption {
          type = lib.types.str;
          default = "192.168.1.1";
          description = "Default gateway IPv4 address";
        };

        interface = lib.mkOption {
          type = lib.types.str;
          default = "en*";
          description = "systemd-networkd interface name or glob for the static address configuration";
        };
      };

      domain = lib.mkOption {
        type = lib.types.str;
        default = "voldemota.xyz";
        description = "Base DNS domain for the homelab";
      };

      host = {
        name = lib.mkOption {
          type = lib.types.str;
          description = "Hostname";
        };

        domain = lib.mkOption {
          type = lib.types.str;
          default = "nether.${config.nether.domain}";
          description = "Domain for the host";
        };

        address = lib.mkOption {
          type = lib.types.str;
          default = "${config.nether.host.name}.${config.nether.host.domain}";
          defaultText = lib.literalExpression ''"''${config.nether.host.name}.''${config.nether.host.domain}"'';
          description = "Full address of the host, derived from name and domain";
        };

        tags = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          description = "Colmena tags for grouping";
        };

        is-laptop = lib.mkOption {
          type = lib.types.bool;
          default = false;
          description = "Whether this host is a laptop and should block suspend/power management.";
        };
      };

      hosts = lib.mkOption {
        type = lib.types.attrsOf lib.types.str;
        default = lib.mapAttrs (_: entry: entry.static-ip) inventory;
        description = "Known host primary addresses by host name";
      };

      service-hosts = lib.mkOption {
        type = lib.types.attrsOf lib.types.str;
        default = lib.mapAttrs (_: entry: entry.service-ip) (
          lib.filterAttrs (_: entry: entry ? service-ip) inventory
        );
        description = "Known host service addresses by host name";
      };

      users = lib.mkOption {
        type = lib.types.attrsOf (
          lib.types.submodule {
            options = {
              description = lib.mkOption {
                type = lib.types.str;
              };
              isDeploy = lib.mkEnableOption "deploy user";
              hashedPassword = lib.mkOption {
                type = lib.types.nullOr lib.types.str;
                default = null;
                description = "Pre-hashed password for sudo/console auth (null for deploy users).";
              };
            };
          }
        );
        description = "Users for the host";
      };

      neovim = lib.mkOption {
        type = lib.types.package;
        description = "Neovim package from dot-nix-neovim";
      };
    };
  };
}
