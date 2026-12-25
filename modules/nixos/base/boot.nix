# Boot: driver necessari in initrd e bootloader Limine (UEFI).
_: {
  boot = {
    # Driver base per dischi e periferiche comuni ai PC reali (nvme/ahci/usb).
    # `vmd`: su gerry l'NVMe (WDC PC SN530) e' dietro Intel VMD (00:0e.0),
    # senza questo modulo il disco root non viene visto in initrd.
    initrd.availableKernelModules = [
      "nvme"
      "vmd"
      "ahci"
      "xhci_pci"
      "usbhid"
      "usb_storage"
      "sd_mod"
    ];

    # Boot UEFI con Limine (al posto di systemd-boot/GRUB).
    loader.efi.canTouchEfiVariables = true;
    loader.limine = {
      enable = true;
      efiSupport = true;
      maxGenerations = 15;
      enableEditor = false;
    };
  };
}
