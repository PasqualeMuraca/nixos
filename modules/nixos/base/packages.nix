# Programmi di sistema disponibili a tutti gli utenti.
{ pkgs, ... }:
{
  environment.systemPackages = with pkgs; [
    git
    vim
    wget
    curl
    htop
    btop
    fastfetch
    pciutils
    usbutils
    killall
    unzip
    zip
    file
  ];
}
