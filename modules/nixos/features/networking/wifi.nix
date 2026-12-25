# Profili Wi-Fi generati da my.networking.wifi.
{ config, lib, ... }:
let
  cfg = config.my.networking;
in
{
  config.networking.networkmanager.ensureProfiles.profiles = lib.mapAttrs' (
    name: w:
    lib.nameValuePair name {
      connection = {
        id = name;
        type = "wifi";
        autoconnect = true;
        autoconnect-priority = w.priority;
      };
      wifi = {
        mode = "infrastructure";
        inherit (w) ssid;
      };
      # I parametri personal (psk) stanno in [wifi-security], quelli
      # enterprise (eduroam/EAP) in [802-1x] nel formato keyfile di NM.
      wifi-security = lib.filterAttrs (_: v: v != null) {
        key-mgmt = w.keyMgmt;
        inherit (w) psk;
      };
      "802-1x" = lib.filterAttrs (_: v: v != null) {
        eap = if w.eap != null then "${w.eap};" else null;
        inherit (w) identity password;
        "phase2-auth" = w.phase2Auth;
      };
      ipv4 =
        (
          if w.staticIPv4 != null then
            {
              method = "manual";
              address1 = "${w.staticIPv4}/24";
              inherit (cfg) gateway;
            }
          else
            {
              method = "auto";
            }
        )
        // lib.optionalAttrs w.useLocalDns {
          ignore-auto-dns = true;
          dns = "127.0.0.1;";
        };
      ipv6 = {
        method = "auto";
      }
      // lib.optionalAttrs w.useLocalDns {
        ignore-auto-dns = true;
        dns = "::1;";
      };
    }
  ) cfg.wifi;
}
