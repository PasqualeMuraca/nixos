_: {
  networking.hostName = "vm";

  my = {
    # Configurazione generica da VM: rete via DHCP (NAT/bridge), niente GPU
    # fisica, niente gaming. DNS Cloudflare DoH come sugli altri host.
    networking.dhcpEthernet = true;

    # Disco virtio tipico di QEMU/KVM; con SATA/SCSI (VirtualBox, VMware,
    # Hyper-V) può essere /dev/sda: controlla con `lsblk` prima di disko.
    disko.device = "/dev/vda";

    # Variante generica x86-64 (non richiede CPU x86-64-v3 come sui PC reali).
    kernel.variant = "bore-lto";
  };

  # Driver aggiuntivi per periferiche virtuali (QEMU/KVM, SCSI).
  # I moduli base (ahci, nvme, xhci_pci, ...) arrivano da modules/nixos/base/boot.nix.
  boot.initrd.availableKernelModules = [
    "virtio_pci"
    "virtio_blk"
    "virtio_scsi"
  ];
}
