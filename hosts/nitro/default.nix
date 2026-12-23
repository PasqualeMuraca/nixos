{ config, lib, pkgs, ... }:
{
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
    snapshots.enable = true;
  };

  services.thermald.enable = true;
  services.power-profiles-daemon.enable = true;

  # Segreti cifrati con sops (chiave age privata in /var/lib/sops-nix/key.txt).
  sops.defaultSopsFile = ../../secrets/nitro.yaml;
  sops.age.keyFile = "/var/lib/sops-nix/key.txt";
  sops.secrets = {
    wifi_home_ssid = { };
    wifi_home_psk = { };
  };
  sops.templates."wifi-env".content = ''
    WIFI_HOME_SSID="${config.sops.placeholder.wifi_home_ssid}"
    WIFI_HOME_PSK="${config.sops.placeholder.wifi_home_psk}"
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
