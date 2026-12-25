# OpenLogi opzionale, attivato per host con my.openlogi.enable.
# Installa il programma, le regole udev e l'agente utente background.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.my.openlogi;
in
{
  options.my.openlogi.enable = lib.mkEnableOption "OpenLogi (periferiche Logitech HID++)";

  config = lib.mkIf cfg.enable {
    programs.openlogi.enable = true;

    systemd.user.services.openlogi-agent = {
      description = "OpenLogi background agent (Logitech HID++ device control)";
      wantedBy = [ "graphical-session.target" ];
      after = [ "graphical-session.target" ];
      serviceConfig = {
        ExecStart = "${pkgs.openlogi}/bin/openlogi-agent";
        Restart = "on-failure";
        RestartSec = 5;
      };
    };
  };
}
