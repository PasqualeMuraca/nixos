# Opzioni my.networking.* usate dagli host per dichiarare LAN e Wi-Fi.
{ lib, ... }:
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
}
