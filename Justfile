install-host HOSTNAME HOST:
  nixos-anywhere \
    --flake .#{{ HOSTNAME }} \
    --generate-hardware-config nixos-generate-config hosts/{{ HOSTNAME }}/hardware.nix \
    --build-on-remote \
    nixos@{{ HOST }}
