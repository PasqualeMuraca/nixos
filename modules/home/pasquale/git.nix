# Configurazione Git dell'utente.
_: {
  programs.git = {
    enable = true;
    settings = {
      user.name = "pasquale";
      user.email = "pasqualemuraca2003@gmail.com";
      init.defaultBranch = "main";
      pull.rebase = true;
    };
  };
}
