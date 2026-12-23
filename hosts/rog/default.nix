{ config, lib, pkgs, ... }:
{
  imports = [ ./disko.nix ];

  networking.hostName = "rog";

  my = {
    networking.staticIPv4 = "192.168.1.2";
    nvidia = {
      enable = true;
      open = true; # RTX 4060 = Turing+, modulo open
      prime.enable = false; # desktop: monitor sul 4060, niente PRIME
    };
    gaming.enable = true;
    snapshots.enable = true;
  };

  boot.initrd.availableKernelModules = [
    "nvme"
    "ahci"
    "xhci_pci"
    "usbhid"
    "sd_mod"
  ];
  hardware.cpu.intel.updateMicrocode = true;
}
