_: {
  imports = [ ./disko.nix ];

  networking.hostName = "nitro";

  my = {
    # LAN statica quando è attaccato il cavo; Wi-Fi casa sotto (DHCP).
    networking = {
      staticIPv4 = "192.168.1.3";

      wifi.casa = {
        # SSID e password arrivano da secrets/nitro.yaml tramite sops-nix
        # (envsubst in ensureProfiles). Non mettere valori in chiaro qui.
        ssid = "$WIFI_HOME_SSID";
        psk = "$WIFI_HOME_PSK";
        keyMgmt = "sae"; # WPA3-Personal
        priority = 50; # più bassa della LAN (100): a casa preferisce il cavo
      };
    };

    # Segreti cifrati con sops (chiave age privata in /var/lib/sops-nix/key.txt).
    wifiSecrets = {
      enable = true;
      sopsFile = ../../secrets/nitro.yaml;
      secrets = [
        "wifi_home_ssid"
        "wifi_home_psk"
      ];
    };

    nvidia = {
      enable = true;
      open = true;
      powerManagement = true;
      dynamicBoost = true;
      prime = {
        enable = true;
        mode = "offload"; # iGPU Intel pilota il pannello, RTX 4060 on demand
        # Verifica con: lspci -D | grep -E 'VGA|3D'
        intelBusId = "PCI:0:2:0";
        nvidiaBusId = "PCI:1:0:0";
        # Nota: 2 monitor esterni oltre al pannello interno (stessi monitor di
        # rog, commutati col KVM). Se gli esterni sono collegati alla dGPU e in
        # offload non si accendono, valutare mode = "sync".
      };
    };
    gaming.enable = true;

    # Bluetooth e OpenLogi su tutti i PC fisici.
    bluetooth.enable = true;
    openlogi.enable = true;

    # Kernel CachyOS ottimizzato per CPU x86-64-v3.
    kernel.variant = "bore-lto-x86_64-v3";
  };

  services.thermald.enable = true;
  services.power-profiles-daemon.enable = true;

  hardware.cpu.intel.updateMicrocode = true;
}
