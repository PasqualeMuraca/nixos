# Configurazione Home Manager dell'utente pasquale.
_: {
  imports = [
    ./cli.nix
    ./git.nix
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
