{ config, lib, pkgs, ... }:
{
  imports = [ ./disko.nix ];

  networking.hostName = "vm";

  my = {
    # Configurazione generica da VM: rete via DHCP (NAT/bridge), niente GPU
    # fisica, niente gaming. DNS Cloudflare DoH come sugli altri host.
    networking.dhcpEthernet = true;

    # Variante generica x86-64 (non richiede CPU x86-64-v3 come sui PC reali).
    kernel.variant = "bore-lto";

    nvidia.enable = false;
    gaming.enable = false;
    snapshots.enable = true; # testa anche Btrfs + Snapper
  };

  # Driver per dischi e periferiche virtuali comuni (QEMU/KVM, SATA, SCSI, USB).
  boot.initrd.availableKernelModules = [
    "virtio_pci"
    "virtio_blk"
    "virtio_scsi"
    "ahci"
    "xhci_pci"
    "usbhid"
    "sd_mod"
    "nvme"
  ];
}
