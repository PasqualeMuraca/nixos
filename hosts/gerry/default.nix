_: {
  networking.hostName = "gerry";

  # HP Laptop 15s-fq2xxx (scheda 87FE), rilevato dalla macchina reale:
  # - CPU Intel i3-1115G4 (Tiger Lake, 2C/4T): supporta x86-64-v3
  # - grafica integrata Intel UHD (PCI 00:02.0, driver i915): nessun NVIDIA
  # - Wi-Fi Realtek RTL8821CE (PCI 10ec:c821, driver rtw88_8821ce): niente LAN
  # - Bluetooth Realtek 8821CE combo (USB 0bda:b00e)
  # - NVMe WDC PC SN530 256G dietro Intel VMD (00:0e.0 -> 10000:e1:00.0):
  #   il modulo `vmd` e' in initrd.availableKernelModules in modules/nixos/base/boot.nix
  # - audio Intel Tiger Lake SOF, touchpad ELAN I2C, batteria
  my = {
    # Nessuna porta Ethernet: solo Wi-Fi casa + eduroam.
    # IP .4 impostato direttamente sul profilo casa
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

    # Segreti cifrati con sops (chiave age privata in /var/lib/sops-nix/key.txt).
    wifiSecrets = {
      enable = true;
      sopsFile = ../../secrets/gerry.yaml;
      secrets = [
        "wifi_home_ssid"
        "wifi_home_psk"
        "eduroam_identity"
        "eduroam_password"
      ];
    };

    # Solo grafica integrata Intel UHD (Tiger Lake): nvidia e gaming restano
    # disattivati. L'i3-1115G4 supporta x86-64-v3, quindi resta la variante
    # di default del kernel CachyOS.
    kernel.variant = "bore-lto-x86_64-v3";
  };

  # Bluetooth integrato Realtek 8821CE (combo con lo stesso modulo Wi-Fi).
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
  };

  services.power-profiles-daemon.enable = true;
  services.thermald.enable = true;

  hardware.cpu.intel.updateMicrocode = true;
}
