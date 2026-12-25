# Impostazioni del demone Nix, garbage collection e pacchetti non liberi.
_: {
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

  # Permette pacchetti non liberi (es. driver NVIDIA, Steam).
  nixpkgs.config.allowUnfree = true;

  # La documentazione NixOS locale e' disattivata per risparmiare spazio.
  documentation.nixos.enable = false;
}
