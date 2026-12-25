# Configurazione Home Manager dell'utente pasquale.
_: {
  imports = [
    ./browser.nix
    ./cli.nix
    ./git.nix
    ./neovim.nix
    ./packages.nix
    ./plasma.nix
    ./shell.nix
  ];

  home = {
    username = "pasquale";
    homeDirectory = "/home/pasquale";
    stateVersion = "26.11";
  };

  programs.home-manager.enable = true;
}
