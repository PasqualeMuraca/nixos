{ config, lib, ... }:
let
  cfg = config.my.networking;
in
{
  options.my.networking = {
    staticIPv4 = lib.mkOption {
      type = lib.types.nullOr lib.types.str;
      default = null;
      example = "192.168.1.2";
      description = "IP statico sul profilo ethernet (null = nessun profilo statico).";
    };
    dhcpEthernet = lib.mkEnableOption "profilo ethernet DHCP con DNS locale (per VM / rete generica)";
    gateway = lib.mkOption {
      type = lib.types.str;
      default = "192.168.1.1";
    };

    wifi = lib.mkOption {
      type = lib.types.attrsOf (
        lib.types.submodule {
          options = {
            ssid = lib.mkOption {
              type = lib.types.str;
              description = "Nome della rete Wi-Fi (SSID).";
            };
            psk = lib.mkOption {
              type = lib.types.nullOr lib.types.str;
              default = null;
              description = "Password per WPA2/WPA3-Personal (non serve per eduroam).";
            };
            keyMgmt = lib.mkOption {
              type = lib.types.str;
              default = "sae";
              description = ''
                Metodo di sicurezza NetworkManager:
                - "sae"      = WPA3-Personal
                - "wpa-psk"  = WPA2/WPA3 transition
                - "wpa-eap"  = Enterprise (eduroam)
              '';
            };
            eap = lib.mkOption {
              type = lib.types.nullOr lib.types.str;
              default = null;
              description = "Metodo EAP per reti enterprise, es. \"peap\".";
            };
            identity = lib.mkOption {
              type = lib.types.nullOr lib.types.str;
              default = null;
              description = "Identità per eduroam/enterprise, es. utente@universita.it.";
            };
            password = lib.mkOption {
              type = lib.types.nullOr lib.types.str;
              default = null;
              description = "Password per eduroam/enterprise.";
            };
            phase2Auth = lib.mkOption {
              type = lib.types.nullOr lib.types.str;
              default = null;
              description = "Autenticazione fase 2 per PEAP, es. \"mschapv2\".";
            };
            priority = lib.mkOption {
              type = lib.types.int;
              default = 40;
              description = "Priorità autoconnect (più alto = preferito). LAN usa 100.";
            };
            staticIPv4 = lib.mkOption {
              type = lib.types.nullOr lib.types.str;
              default = null;
              description = "IP statico opzionale per questo profilo Wi-Fi (null = DHCP).";
            };
            useLocalDns = lib.mkOption {
              type = lib.types.bool;
              default = true;
              description = ''
                true  = usa il resolver locale cifrato (Cloudflare DoH via dnscrypt-proxy)
                        e ignora i DNS forniti dalla rete.
                false = usa IP e DNS forniti dalla rete (DHCP/RDNSS), es. eduroam.
              '';
            };
          };
        }
      );
      default = { };
      description = "Profili Wi-Fi dichiarativi per NetworkManager.";
    };
  };

  # Profilo ethernet con IP statico, valido su qualsiasi scheda cablata.
  # I profili Wi-Fi vengono generati da my.networking.wifi.
  config = {
    networking.networkmanager.ensureProfiles.profiles =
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
      }
      // lib.mapAttrs' (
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
            inherit (w) eap identity password;
            "phase2-auth" = w.phase2Auth;
          };
          ipv4 =
            (
              if w.staticIPv4 != null then
                {
                  method = "manual";
                  addresses = "${w.staticIPv4}/24";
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
  };
}
