{ pkgs, ... }:
{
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
  };

  # Due monitor collegati alla RTX 4060 (gli stessi monitor di nitro, via KVM).
  # Plasma li configura automaticamente; non serve configurazione X11.

  # Bluetooth per Galaxy Buds 2, mouse e tastiera Logitech.
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
  };

  # OpenLogi: companion per periferiche Logitech HID++.
  # Il modulo nixpkgs installa pacchetto e regole udev; l'agente utente
  # `openlogi-agent` lo avviamo qui con un servizio systemd dedicato.
  programs.openlogi.enable = true;
  systemd.user.services.openlogi-agent = {
    description = "OpenLogi background agent (Logitech HID++ device control)";
    wantedBy = [ "graphical-session.target" ];
    after = [ "graphical-session.target" ];
    serviceConfig = {
      ExecStart = "${pkgs.openlogi}/bin/openlogi-agent";
      Restart = "on-failure";
      RestartSec = 5;
    };
  };

  hardware.cpu.intel.updateMicrocode = true;
}
