# Strumenti CLI e integrazioni della shell.
_: {
  programs = {
    direnv = {
      enable = true;
      nix-direnv.enable = true;
    };

    fzf.enable = true;
    zoxide.enable = true;
    bat.enable = true;
    eza.enable = true;

    # Installa lazygit (interfaccia Git a terminale).
    # LazyVim lo richiama con la scorciatoia <leader>gg.
    lazygit.enable = true;
  };
}
