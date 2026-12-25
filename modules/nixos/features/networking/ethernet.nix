# Profili ethernet generati da my.networking.staticIPv4 / dhcpEthernet.
{ config, lib, ... }:
let
  cfg = config.my.networking;
in
{
  config.networking.networkmanager.ensureProfiles.profiles =
    # Profilo ethernet con IP statico, valido su qualsiasi scheda cablata.
    lib.optionalAttrs (cfg.staticIPv4 != null) {
      "lan-static" = {
        connection = {
          id = "lan-static";
          type = "ethernet";
          autoconnect = true;
          autoconnect-priority = 100;
        };
        ipv4 = {
          method = "manual";
          addresses = "${cfg.staticIPv4}/24";
          inherit (cfg) gateway;
          ignore-auto-dns = true;
          dns = "127.0.0.1;";
        };
        ipv6 = {
          method = "auto";
          ignore-auto-dns = true;
          dns = "::1;";
        };
      };
    }
    // lib.optionalAttrs cfg.dhcpEthernet {
      "lan-dhcp" = {
        connection = {
          id = "lan-dhcp";
          type = "ethernet";
          autoconnect = true;
          autoconnect-priority = 100;
        };
        ipv4 = {
          method = "auto";
          ignore-auto-dns = true;
          dns = "127.0.0.1;";
        };
        ipv6 = {
          method = "auto";
          ignore-auto-dns = true;
          dns = "::1;";
        };
      };
    };
}
