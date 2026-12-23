{ config, pkgs, lib, ... }:
{
  home = {
    username = "pasquale";
    homeDirectory = "/home/pasquale";
    stateVersion = "26.11";

    packages = with pkgs; [
      gh
      neovim
      tmux
      ripgrep
      jq
      python3
      nodejs
      gcc
      gnumake
      rustc
      cargo
    ];
  };

  # Plasma: lingua inglese (en_US) ma formati gg/mm/aaaa e 24h (en_GB).
  # Nota: Plasma usa questo file al posto del locale di sistema.
  xdg.configFile."plasma-localerc".text = ''
    [Formats]
    LANG=en_US.UTF-8
    LC_NUMERIC=en_US.UTF-8
    LC_MONETARY=en_US.UTF-8
    LC_TIME=en_GB.UTF-8
    LC_PAPER=en_US.UTF-8
    LC_NAME=en_US.UTF-8
    LC_ADDRESS=en_US.UTF-8
    LC_TELEPHONE=en_US.UTF-8
    LC_MEASUREMENT=en_US.UTF-8

    [Translations]
    LANGUAGE=en_US
  '';

  programs = {
    home-manager.enable = true;

    bash = {
      enable = true;
      shellAliases = {
        ll = "eza -la";
        rebuild = "sudo nixos-rebuild switch --flake ~/nixos#$(hostname)";
        update = "nix flake update --flake ~/nixos && sudo nixos-rebuild switch --flake ~/nixos#$(hostname)";
      };
    };

    git = {
      enable = true;
      settings = {
        user.name = "pasquale";
        user.email = "pasqualemuraca2003@gmail.com";
        init.defaultBranch = "main";
        pull.rebase = true;
      };
    };

    direnv = {
      enable = true;
      nix-direnv.enable = true;
    };

    fzf.enable = true;
    zoxide.enable = true;
    bat.enable = true;
    eza.enable = true;
  };
}
