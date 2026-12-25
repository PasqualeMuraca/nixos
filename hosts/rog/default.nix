_: {
  imports = [ ./disko.nix ];

  networking.hostName = "rog";

  my = {
    # Desktop sempre via cavo LAN. La scheda Wi-Fi/Bluetooth combo viene usata
    # solo per il Bluetooth (Galaxy Buds 2 + mouse/tastiera Logitech).
    networking.staticIPv4 = "192.168.1.2";

    nvidia = {
      enable = true;
      open = true; # RTX 4060 = Turing+, modulo open
      prime.enable = false; # desktop: monitor direttamente sulla 4060
    };

    gaming.enable = true;

    # Bluetooth e OpenLogi per Galaxy Buds 2, mouse e tastiera Logitech.
    bluetooth.enable = true;
    openlogi.enable = true;

    # Kernel CachyOS ottimizzato per CPU x86-64-v3 (i5-9600K).
    kernel.variant = "bore-lto-x86_64-v3";
  };

  # Due monitor collegati alla RTX 4060 (gli stessi monitor di nitro, via KVM).
  # Plasma li configura automaticamente; non serve configurazione X11.

  hardware.cpu.intel.updateMicrocode = true;
}
