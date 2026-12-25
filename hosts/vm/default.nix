_: {
  imports = [ ./disko.nix ];

  networking.hostName = "vm";

  my = {
    # Configurazione generica da VM: rete via DHCP (NAT/bridge), niente GPU
    # fisica, niente gaming. DNS Cloudflare DoH come sugli altri host.
    networking.dhcpEthernet = true;

    # Disco virtio /dev/vda e layout Btrfs in hosts/vm/disko.nix.
    # Se la VM usa un disco SATA/SCSI (VirtualBox, VMware, Hyper-V, ...)
    # controlla con `lsblk` e aggiorna il device in hosts/vm/disko.nix.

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
