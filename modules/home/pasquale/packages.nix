# Pacchetti installati nell'ambiente dell'utente.
{ pkgs, ... }:
{
  home.packages = with pkgs; [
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
}
