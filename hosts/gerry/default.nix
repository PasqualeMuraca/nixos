{ config, lib, pkgs, ... }:
{
  imports = [ ./disko.nix ];

  networking.hostName = "gerry";

  my = {
    # HP 15-fq: nessuna porta LAN, quindi niente profilo ethernet statico.
    # Wi-Fi casa + eduroam; IP .4 impostato direttamente sul profilo casa
    # (oppure prenotazione DHCP sul router per il MAC).
    networking = {
      wifi = {
        casa = {
          # SSID e password arrivano da secrets/gerry.yaml tramite sops-nix
          # (envsubst in ensureProfiles). Non mettere valori in chiaro qui.
          ssid = "$WIFI_HOME_SSID";
          psk = "$WIFI_HOME_PSK";
          keyMgmt = "sae"; # WPA3-Personal
          staticIPv4 = "192.168.1.4";
          priority = 50;
        };

        eduroam = {
          ssid = "eduroam";
          keyMgmt = "wpa-eap";
          eap = "peap";
          phase2Auth = "mschapv2";
          # Identità e password arrivano da secrets/gerry.yaml.
          identity = "$EDUROAM_IDENTITY";
          password = "$EDUROAM_PASSWORD";
          # eduroam: IP e DNS automatici dalla rete (DHCP), niente IP statico
          # né DNS cifrato locale: in molte università eduroam non funziona
          # con IP statico o DNS privati/DoH. Sul Wi-Fi di casa resta DoH.
          useLocalDns = false;
          priority = 40; # preferisce casa quando è in casa
        };
      };
    };

    nvidia.enable = false; # solo grafica integrata Intel (i3)
    gaming.enable = false;
    snapshots.enable = true;
  };

  services.power-profiles-daemon.enable = true;

  # Segreti cifrati con sops (chiave age privata in /var/lib/sops-nix/key.txt).
  sops.defaultSopsFile = ../../secrets/gerry.yaml;
  sops.age.keyFile = "/var/lib/sops-nix/key.txt";
  sops.secrets = {
    wifi_home_ssid = { };
    wifi_home_psk = { };
    eduroam_identity = { };
    eduroam_password = { };
  };
  sops.templates."wifi-env".content = ''
    WIFI_HOME_SSID="${config.sops.placeholder.wifi_home_ssid}"
    WIFI_HOME_PSK="${config.sops.placeholder.wifi_home_psk}"
    EDUROAM_IDENTITY="${config.sops.placeholder.eduroam_identity}"
    EDUROAM_PASSWORD="${config.sops.placeholder.eduroam_password}"
  '';
  networking.networkmanager.ensureProfiles.environmentFiles = [
    config.sops.templates."wifi-env".path
  ];

  boot.initrd.availableKernelModules = [
    "nvme"
    "ahci"
    "xhci_pci"
    "usbhid"
    "sd_mod"
  ];
  hardware.cpu.intel.updateMicrocode = true;
}
