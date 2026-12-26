# Pacchetti installati nell'ambiente dell'utente.
# Neovim e' gestito in neovim.nix, lazygit in cli.nix e LibreWolf in browser.nix;
# qui restano gli altri strumenti da riga di comando e i toolchain di sviluppo
# (gcc, gnumake, rustc, cargo), disponibili globalmente nel PATH.
{ pkgs, ... }:
{
  home.packages = with pkgs; [
    gh # GitHub CLI (`gh auth login`, `gh pr`, `gh repo`, ...)
    micro # editor di testo semplice da terminale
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
