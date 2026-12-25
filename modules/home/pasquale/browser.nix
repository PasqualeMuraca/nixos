# Browser predefinito: LibreWolf (fork privacy di Firefox, NON Firefox).
# Non abilitiamo `programs.firefox`: l'unico browser gestito qui e' LibreWolf.
_: {
  # Installa pkgs.librewolf e lo configura tramite Home Manager.
  # Il pacchetto predefinito di questo modulo e' `pkgs.librewolf`.
  programs.librewolf.enable = true;

  # Rende LibreWolf il browser predefinito per pagine web e link http/https.
  # `xdg.mimeApps.enable = true` fa generare da Home Manager il file
  # ~/.config/mimeapps.list con queste associazioni.
  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "text/html" = "librewolf.desktop";
      "application/xhtml+xml" = "librewolf.desktop";
      "x-scheme-handler/http" = "librewolf.desktop";
      "x-scheme-handler/https" = "librewolf.desktop";
    };
  };
}
