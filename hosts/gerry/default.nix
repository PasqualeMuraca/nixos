{ config, lib, pkgs, ... }:
{
  imports = [ ./disko.nix ];

  networking.hostName = "gerry";

  my = {
    networking.staticIPv4 = "192.168.1.4";
    nvidia.enable = false; # HP 15-fq: solo Radeon integrata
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
  hardware.cpu.amd.updateMicrocode = true;
}
