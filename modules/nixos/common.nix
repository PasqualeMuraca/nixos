{ pkgs, ... }:
{
  # Driver base per dischi e periferiche comuni ai PC reali (nvme/ahci/usb).
  boot.initrd.availableKernelModules = [
    "nvme"
    "ahci"
    "xhci_pci"
    "usbhid"
    "sd_mod"
  ];

  # Boot UEFI con Limine (al posto di systemd-boot/GRUB).
  boot.loader.efi.canTouchEfiVariables = true;
  boot.loader.limine = {
    enable = true;
    efiSupport = true;
    maxGenerations = 15;
    enableEditor = false;
  };

  networking.networkmanager.enable = true;
  networking.firewall.enable = true;

  # Inglese. LC_TIME=en_GB da' data gg/mm/aaaa e orario 24h.
  time.timeZone = "Europe/Rome";
  i18n.defaultLocale = "en_US.UTF-8";
  i18n.extraLocaleSettings.LC_TIME = "en_GB.UTF-8";

  # Tastiera: assunto layout italiano. Metti "us" se usi quello americano.
  console.keyMap = "it";
  services.xserver.xkb.layout = "it";

  # Audio: PipeWire + WirePlumber (lo standard nel 2026, anche per gaming)
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    wireplumber.enable = true;
  };

  hardware.graphics.enable = true;
  services.libinput.enable = true;
  services.upower.enable = true;
  services.fstrim.enable = true;
  zramSwap.enable = true;

  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    auto-optimise-store = true;
  };
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 21d";
  };
  nixpkgs.config.allowUnfree = true;

  users.users.pasquale = {
    isNormalUser = true;
    description = "Pasquale";
    extraGroups = [
      "wheel"
      "networkmanager"
      "video"
      "render"
      "input"
      "audio"
    ];
    # sha512-crypt di "pasquale": cambiala al primo login con `passwd`
    hashedPassword = "$6$NPg8uSje03afPviF$kB78.YH0l0idfbHJFDQtWkgrjKFpWNPVYgDZYsm3xZW6EzTZod1hIQDsWr5X3zWSyCyjF1UHLfSsEmxExn94Y.";
  };
  security.sudo.wheelNeedsPassword = true;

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
  environment.sessionVariables.NIXOS_OZONE_WL = "1";
  programs.dconf.enable = true;
  documentation.nixos.enable = false;

  system.stateVersion = "26.11";
}
