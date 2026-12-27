# Nether

This repository contains the NixOS configurations for my homelab servers. The entire setup is managed using Nix Flakes to ensure it is reproducible, declarative, and version-controlled. Secrets are encrypted with sops-nix.

| Host | Role | Static IP | Service IP | Kind |
| --- | --- | --- | --- | --- |
| `k3s-control` | Main Kubernetes machine (k3s control plane) | 192.168.1.236 | N/A | Desktop |
| `nas-control` | NAS (ZFS, Samba, NFS server) and Kubernetes agent | 192.168.1.234 | 192.168.1.235 | Desktop |
| `net-control` | Network management: nginx ingress, Pi-hole, NetBird | 192.168.1.230 | 192.168.1.231 | Laptop |
| `services-control` | Services Kubernetes depends on, and game servers | 192.168.1.232 | 192.168.1.233 | Laptop |

## Usage

You'll need Nix with flakes enabled. Running `direnv allow` loads a devShell with everything used below (Colmena, sops, nixos-anywhere, ...). Machines are deployed over SSH as the `deploy` user, which has passwordless sudo and key-only access.

To check that a configuration builds:

```sh
nix build .#nixosConfigurations.<host>.config.system.build.toplevel
```

To deploy it:

```sh
colmena apply --on <host>
```

## Installing a new host

`just install-host <hostname> <host>` provisions a blank machine with `nixos-anywhere`: it installs the flake configuration for `<hostname>`, generates its `hardware.nix` from the target machine, and builds remotely.

## License

MIT — see [LICENSE](LICENSE).
