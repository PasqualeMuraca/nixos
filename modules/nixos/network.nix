{ config, lib, pkgs, ... }:
let
  cfg = config.my.networking;
in
{
  options.my.networking = {
    staticIPv4 = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "192.168.1.2";
      description = "IP statico sul profilo ethernet (null = DHCP).";
    };
    gateway = lib.mkOption {
      type = lib.types.str;
      default = "192.168.1.1";
    };
    dns = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ "192.168.1.1" ];
    };
  };

  # Profilo NetworkManager "lan-static": vale per qualsiasi scheda ethernet.
  # In Wi-Fi serve un profilo wifi con SSID/PSK oppure una prenotazione DHCP
  # sul router per il MAC del portatile.
  config = lib.mkIf (cfg.staticIPv4 != null) {
    networking.networkmanager.ensureProfiles.profiles."lan-static" = {
      connection = {
        id = "lan-static";
        type = "ethernet";
        autoconnect = true;
        autoconnect-priority = 100;
      };
      ipv4 = {
        method = "manual";
        addresses = "${cfg.staticIPv4}/24";
        gateway = cfg.gateway;
        dns = lib.concatMapStrings (d: "${d};") cfg.dns;
      };
      ipv6.method = "auto";
    };
  };
}
