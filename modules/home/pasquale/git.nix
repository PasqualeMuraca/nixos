# Configurazione Git dell'utente.
_: {
  programs.git = {
    enable = true;

    # Firma di commit e tag con chiave SSH (da registrare su GitHub come
    # signing key: `gh ssh-key add ~/.ssh/id_ed25519.pub --type signing`).
    signing = {
      format = "ssh";
      key = "~/.ssh/id_ed25519.pub";
      signByDefault = true;
    };

    settings = {
      user.name = "pasquale";
      user.email = "pasqualemuraca2003@gmail.com";
      init.defaultBranch = "main";
      pull.rebase = true;
    };
  };
}
