# Desktop grafico: KDE Plasma 6 con display manager SDDM.
# Plasma 6 include gia' Konsole (terminale), Dolphin (file manager) e
# System Settings (impostazioni di sistema): non serve aggiungerli altrove.
_: {
  services = {
    xserver.enable = true;
    desktopManager.plasma6.enable = true;
    displayManager.sddm.enable = true;
  };

  programs.dconf.enable = true;
  environment.sessionVariables.NIXOS_OZONE_WL = "1";
}
