# Moduli NixOS condivisi da tutti gli host.
# Ogni file in base/ o features/ ha una sola responsabilità.
_: {
  imports = [
    ./base/audio.nix
    ./base/boot.nix
    ./base/desktop.nix
    ./base/hardware.nix
    ./base/locale.nix
    ./base/networkmanager.nix
    ./base/nix.nix
    ./base/packages.nix
    ./base/users.nix
    ./base/version.nix

    ./features/bluetooth.nix
    ./features/disko.nix
    ./features/dns.nix
    ./features/gaming.nix
    ./features/kernel.nix
    ./features/openlogi.nix
    ./features/networking/ethernet.nix
    ./features/networking/options.nix
    ./features/networking/wifi.nix
    ./features/nvidia.nix
    ./features/snapshots.nix
    ./features/wifi-secrets.nix
  ];
}
