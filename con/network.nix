{ config, ... }:
{
  networking.hostName = config.nether.host.name;
}
