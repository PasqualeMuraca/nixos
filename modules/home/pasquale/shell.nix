# Shell bash e alias comodi (rebuild/update).
_: {
  programs.bash = {
    enable = true;
    shellAliases = {
      ll = "eza -la";
      rebuild = "sudo nixos-rebuild switch --flake ~/nixos#$(hostname)";
      update = "nix flake update --flake ~/nixos && sudo nixos-rebuild switch --flake ~/nixos#$(hostname)";
    };
  };
}
