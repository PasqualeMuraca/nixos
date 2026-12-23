{ config, lib, pkgs, ... }:
{
  imports = [ ./disko.nix ];

  networking.hostName = "nitro";

  my = {
    networking.staticIPv4 = "192.168.1.3";
    nvidia = {
      enable = true;
      open = true;
      powerManagement = true;
      dynamicBoost = true;
      prime = {
        enable = true;
        mode = "offload";
        # Verifica con: lspci -D | grep -E 'VGA|3D'
        intelBusId = "PCI:0:2:0";
        nvidiaBusId = "PCI:1:0:0";
      };
    };
    gaming.enable = true;
    snapshots.enable = true;
  };

  services.thermald.enable = true;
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
