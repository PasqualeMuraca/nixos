# Lingua, fuso orario e layout tastiera.
_: {
  # Inglese. LC_TIME=en_GB da' data gg/mm/aaaa e orario 24h.
  time.timeZone = "Europe/Rome";
  i18n.defaultLocale = "en_US.UTF-8";
  i18n.extraLocaleSettings.LC_TIME = "en_GB.UTF-8";

  # Tastiera: assunto layout italiano. Metti "us" se usi quello americano.
  console.keyMap = "it";
  services.xserver.xkb.layout = "it";
}
