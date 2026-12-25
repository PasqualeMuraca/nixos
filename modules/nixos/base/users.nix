# Utente principale e permessi sudo.
_: {
  users.users.pasquale = {
    isNormalUser = true;
    description = "Pasquale";
    extraGroups = [
      "wheel"
      "networkmanager"
      "video"
      "render"
      "input"
      "audio"
    ];
    # sha512-crypt di "pasquale": cambiala al primo login con `passwd`
    hashedPassword = "$6$NPg8uSje03afPviF$kB78.YH0l0idfbHJFDQtWkgrjKFpWNPVYgDZYsm3xZW6EzTZod1hIQDsWr5X3zWSyCyjF1UHLfSsEmxExn94Y.";
  };

  security.sudo.wheelNeedsPassword = true;
}
