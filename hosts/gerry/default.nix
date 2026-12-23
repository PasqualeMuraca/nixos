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
          # TODO: inserire SSID e password del Wi-Fi di casa (WPA3-Personal).
          ssid = "DA_COMPLETARE_SSID_CASA";
          psk = "DA_COMPLETARE_PASSWORD_CASA";
          keyMgmt = "sae"; # WPA3-Personal
          staticIPv4 = "192.168.1.4";
          priority = 50;
        };

        eduroam = {
          ssid = "eduroam";
          keyMgmt = "wpa-eap";
          eap = "peap";
          phase2Auth = "mschapv2";
          # TODO: inserire le credenziali eduroam della tua università.
          identity = "DA_COMPLETARE@universita.it";
          password = "DA_COMPLETARE_PASSWORD_EDUROAM";
          priority = 40; # preferisce casa quando è in casa
        };
      };
    };

    nvidia.enable = false; # solo grafica integrata Intel (i3)
    gaming.enable = false;
    snapshots.enable = true;
  };

  services.power-profiles-daemon.enable = true;

  boot.initrd.availableKernelModules = [
    "nvme"
    "ahci"
    "xhci_pci"
    "usbhid"
    "sd_mod"
  ];
  hardware.cpu.intel.updateMicrocode = true;
}
